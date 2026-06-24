import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAccessibleObjects from '@salesforce/apex/MassDeleteConsoleController.getAccessibleObjects';
import getObjectFields from '@salesforce/apex/MassDeleteConsoleController.getObjectFields';
import getRecords from '@salesforce/apex/MassDeleteConsoleController.getRecords';
import deleteRecords from '@salesforce/apex/MassDeleteConsoleController.deleteRecords';
import getRecordsForExport from '@salesforce/apex/MassDeleteConsoleController.getRecordsForExport';

let ROW_ID = 0;
const PAGE_SIZE = 50;
const PRIORITY_FIELDS = ['Name', 'CreatedDate', 'LastModifiedDate', 'OwnerId'];

const OPERATORS_TEXT = [
    { label: 'Contains', value: 'LIKE' },
    { label: 'Equals', value: '=' },
    { label: 'Not Equals', value: '!=' },
    { label: 'Is Empty', value: 'IS_NULL' },
    { label: 'Is Not Empty', value: 'IS_NOT_NULL' }
];
const OPERATORS_NUMBER = [
    { label: 'Equals', value: '=' },
    { label: 'Not Equals', value: '!=' },
    { label: 'Greater Than', value: '>' },
    { label: 'Less Than', value: '<' },
    { label: 'Greater or Equal', value: '>=' },
    { label: 'Less or Equal', value: '<=' },
    { label: 'Is Empty', value: 'IS_NULL' },
    { label: 'Is Not Empty', value: 'IS_NOT_NULL' }
];
const OPERATORS_DATE = [
    { label: 'Equals', value: '=' },
    { label: 'Not Equals', value: '!=' },
    { label: 'After', value: '>' },
    { label: 'Before', value: '<' },
    { label: 'On or After', value: '>=' },
    { label: 'On or Before', value: '<=' },
    { label: 'Is Empty', value: 'IS_NULL' },
    { label: 'Is Not Empty', value: 'IS_NOT_NULL' }
];
const OPERATORS_PICKLIST = [
    { label: 'Equals', value: '=' },
    { label: 'Not Equals', value: '!=' },
    { label: 'Is Empty', value: 'IS_NULL' },
    { label: 'Is Not Empty', value: 'IS_NOT_NULL' }
];
const OPERATORS_BOOLEAN = [
    { label: 'Is True', value: '=true' },
    { label: 'Is False', value: '=false' }
];
const OPERATORS_ID = [
    { label: 'Equals', value: '=' },
    { label: 'Not Equals', value: '!=' },
    { label: 'Is Empty', value: 'IS_NULL' },
    { label: 'Is Not Empty', value: 'IS_NOT_NULL' }
];
const BOOLEAN_OPTIONS = [
    { label: 'True', value: 'true' },
    { label: 'False', value: 'false' }
];

function getFieldMeta(dataType) {
    if (!dataType) return { operators: OPERATORS_TEXT, inputType: 'text' };
    const t = dataType.toUpperCase();
    if (t === 'PICKLIST' || t === 'MULTIPICKLIST') return { operators: OPERATORS_PICKLIST, inputType: 'picklist', isPicklist: true };
    if (t === 'BOOLEAN') return { operators: OPERATORS_BOOLEAN, inputType: 'boolean', isBoolean: true };
    if (t === 'DATE') return { operators: OPERATORS_DATE, inputType: 'date', isDate: true };
    if (t === 'DATETIME') return { operators: OPERATORS_DATE, inputType: 'datetime', isDateTime: true };
    if (['DOUBLE', 'INTEGER', 'LONG', 'CURRENCY', 'PERCENT'].includes(t)) return { operators: OPERATORS_NUMBER, inputType: 'number', isNumber: true };
    if (t === 'ID' || t === 'REFERENCE') return { operators: OPERATORS_ID, inputType: 'text', isId: true };
    return { operators: OPERATORS_TEXT, inputType: 'text' };
}

export default class MassDeleteConsole extends LightningElement {

    @track isLoadingObjects = true;
    @track objectOptions = [];
    @track selectedObject;

    @track fieldOptions = [];
    fieldMetaMap = {};

    @track columnOptions = [];
    @track selectedColumns = [];

    // ── KEY FIX: filterRows ko Map ke roop mein store karo
    // Array of plain objects as @track — spread pe deep reactivity lose hoti hai
    // Isliye hum ek dedicated Map use karte hain aur array sirf render ke liye
    _filterRowMap = new Map();   // key → row data (source of truth)
    @track filterRows = [];          // derived array for template iteration

    @track records = [];
    @track columns = [];
    @track selectedRecordIds = [];

    @track showDeleteModal = false;
    @track isSearching = false;
    @track isDeleting = false;
    @track isLoadingMore = false;

    @track currentOffset = 0;
    @track hasMoreRecords = false;

    @track currentStep = 'object';
    @track wantsFilter = null;

    @track filterLogic = '';
    @track filterLogicError = '';

    // ── Sync Map → reactive array (call after every Map mutation) ─────────────
    _syncFilterRows() {
        // JSON round-trip forces LWC to see a completely new array → re-render
        this.filterRows = JSON.parse(JSON.stringify([...this._filterRowMap.values()]));
    }

    // ─── Step Navigation ───────────────────────────────────────────────────────
    goToFilterChoice() { this.currentStep = 'filterChoice'; }

    chooseNoFilter() {
        this.wantsFilter = false;
        this._filterRowMap = new Map();
        this.filterRows = [];
        this.filterLogic = '';
        this.filterLogicError = '';
        this.currentStep = 'columns';
    }

    chooseWithFilter() {
        this.wantsFilter = true;
        if (this._filterRowMap.size === 0) this._addFilterRowInternal();
        this.currentStep = 'filters';
    }

    goToColumnsStep() {
        if (!this._validateFilters()) return;
        this.currentStep = 'columns';
    }

    goBackToFilterChoice() { this.currentStep = 'filterChoice'; }
    goBackToColumns() { this.currentStep = 'columns'; }

    async goToResultsStep() {
        this.currentStep = 'results';
        await this.handleSearch();
    }

    get isObjectStep() { return this.currentStep === 'object'; }
    get isFilterChoiceStep() { return this.currentStep === 'filterChoice'; }
    get isFiltersStep() { return this.currentStep === 'filters'; }
    get isColumnsStep() { return this.currentStep === 'columns'; }
    get isResultsStep() { return this.currentStep === 'results'; }

    get stepNumber() {
        return { object: '1', filterChoice: '2', filters: '3', columns: '4', results: '5' }[this.currentStep] || '1';
    }

    goBackFromColumns() {
        this.currentStep = this.wantsFilter ? 'filters' : 'filterChoice';
    }

    // ─── Filter Logic ──────────────────────────────────────────────────────────
    handleFilterLogicChange(event) {
        this.filterLogic = event.target.value;
        this.filterLogicError = '';
    }

    // ─── Filter Validation ─────────────────────────────────────────────────────
    _validateFilters() {
        let valid = true;

        // Validate each row
        for (const [key, row] of this._filterRowMap) {
            const errors = {};
            if (!row.fieldName) { errors.fieldName = 'Please select a field'; valid = false; }
            if (!row.operator) { errors.operator = 'Please select an operator'; valid = false; }

            const noValue = row.operator === 'IS_NULL' || row.operator === 'IS_NOT_NULL';
            if (!noValue && row.fieldName) {
                if (row.value === null || row.value === undefined || String(row.value).trim() === '') {
                    errors.value = 'Please enter a value';
                    valid = false;
                }
            }
            this._filterRowMap.set(key, { ...row, errors });
        }
        this._syncFilterRows();

        if (valid && !this._validateFilterLogic()) valid = false;

        if (!valid) {
            this.showToast('Incomplete Filters', 'Please complete all filter conditions before proceeding.', 'error');
        }
        return valid;
    }

    _validateFilterLogic() {
        const logic = (this.filterLogic || '').trim();
        if (!logic) { this.filterLogicError = ''; return true; }

        const conditionCount = this._filterRowMap.size;
        const errors = [];
        const OPERATORS = new Set(['AND', 'OR']);
        const tokens = logic.replace(/\(/g, ' ( ').replace(/\)/g, ' ) ')
            .toUpperCase().split(/\s+/).filter(t => t.length > 0);

        const usedConditions = new Set();
        let depth = 0, prevToken = null;
        const levelOperator = new Map();

        for (const token of tokens) {
            if (token === '(') {
                depth++;
                levelOperator.delete(depth);
                if (prevToken !== null && prevToken !== '(' && !OPERATORS.has(prevToken))
                    errors.push(`Unexpected "(" after "${prevToken}"`);
            } else if (token === ')') {
                depth--;
                if (depth < 0) { errors.push('Unexpected ")"'); depth = 0; }
                if (prevToken === 'AND' || prevToken === 'OR' || prevToken === '(')
                    errors.push(`Unexpected ")" after "${prevToken}"`);
            } else if (OPERATORS.has(token)) {
                if (prevToken === null || prevToken === '(') errors.push(`Cannot start with "${token}"`);
                if (OPERATORS.has(prevToken)) {
                    errors.push(`Invalid: "${prevToken} ${token}"`);
                } else {
                    if (levelOperator.has(depth) && levelOperator.get(depth) !== token) {
                        errors.push(`Mixed operators (${levelOperator.get(depth)} and ${token}) must be separated by parentheses`);
                    } else {
                        levelOperator.set(depth, token);
                    }
                }
            } else {
                const num = Number(token);
                if (!Number.isInteger(num) || String(Math.floor(num)) !== token)
                    errors.push(`Unknown token: "${token}"`);
                else if (num < 1 || num > conditionCount)
                    errors.push(`Condition ${num} doesn't exist (only ${conditionCount} defined)`);
                else usedConditions.add(num);
                if (prevToken !== null && prevToken !== '(' && !OPERATORS.has(prevToken))
                    errors.push(`Missing operator before "${token}"`);
            }
            prevToken = token;
        }

        if (depth !== 0) errors.push('Unbalanced parentheses');
        if (OPERATORS.has(tokens[tokens.length - 1])) errors.push('Cannot end with an operator');
        for (let n = 1; n <= conditionCount; n++) {
            if (!usedConditions.has(n)) errors.push(`Condition ${n} not referenced in Filter Logic`);
        }

        this.filterLogicError = errors.join('\n');
        return errors.length === 0;
    }

    // ─── Object Loading ────────────────────────────────────────────────────────
    connectedCallback() { this.loadObjects(); }

    async loadObjects() {
        this.isLoadingObjects = true;
        try {
            const result = await getAccessibleObjects();
            this.objectOptions = result.map(item => ({ label: item.label, value: item.apiName }));
        } catch (error) {
            this.showToast('Error', 'Could not load objects', 'error');
        } finally {
            this.isLoadingObjects = false;
        }
    }

    async handleObjectChange(event) {
        this.isSearching = true;
        try {
            this.selectedObject = event.detail.value;
            this.records = [];
            this._filterRowMap = new Map();
            this.filterRows = [];
            this.filterLogic = '';
            this.filterLogicError = '';
            this.currentOffset = 0;
            this.hasMoreRecords = false;
            this.wantsFilter = null;

            const result = await getObjectFields({ objectApiName: this.selectedObject });

            this.fieldOptions = result.map(item => ({ label: item.label, value: item.apiName }));
            this.columnOptions = [...this.fieldOptions];

            this.fieldMetaMap = {};
            result.forEach(item => {
                this.fieldMetaMap[item.apiName] = {
                    dataType: item.dataType,
                    isPicklist: item.isPicklist,
                    picklistValues: (item.picklistValues || []).map(pv => ({ label: pv.label, value: pv.value }))
                };
            });

            const availableApiNames = result.map(item => item.apiName);
            const defaults = PRIORITY_FIELDS.filter(f => availableApiNames.includes(f));
            for (const item of result) {
                if (defaults.length >= 5) break;
                if (!defaults.includes(item.apiName)) defaults.push(item.apiName);
            }
            this.selectedColumns = defaults;
            this.currentStep = 'filterChoice';

        } catch (error) {
            this.showToast('Error', this.extractError(error), 'error');
        } finally {
            this.isSearching = false;
        }
    }

    handleColumnsChange(event) {
        this.selectedColumns = event.detail.value;
    }

    // ─── Filter Row CRUD — always via Map ─────────────────────────────────────
    _addFilterRowInternal() {
        const key = 'row_' + (ROW_ID++);
        this._filterRowMap.set(key, {
            key,
            fieldName: '',
            operator: '',
            value: '',
            operators: OPERATORS_TEXT,
            inputType: 'text',
            isPicklist: false,
            isBoolean: false,
            isDate: false,
            isDateTime: false,
            isNumber: false,
            valueOptions: [],
            valueHidden: false,
            errors: {}
        });
        this._syncFilterRows();
    }

    addFilterRow() {
        this._addFilterRowInternal();
    }

    removeFilterRow(event) {
        const rowKey = event.target.dataset.key;
        this._filterRowMap.delete(rowKey);
        this._syncFilterRows();
        this.filterLogicError = '';
    }

    handleFieldChange(event) {
        const rowKey = event.target.dataset.key;
        const fieldName = event.detail.value;
        const meta = this.fieldMetaMap[fieldName] || {};
        const typeMeta = getFieldMeta(meta.dataType);

        const existing = this._filterRowMap.get(rowKey) || {};
        this._filterRowMap.set(rowKey, {
            ...existing,
            fieldName,
            operator: '',
            value: '',
            operators: typeMeta.operators,
            inputType: typeMeta.inputType,
            isPicklist: !!typeMeta.isPicklist,
            isBoolean: !!typeMeta.isBoolean,
            isDate: !!typeMeta.isDate,
            isDateTime: !!typeMeta.isDateTime,
            isNumber: !!typeMeta.isNumber,
            valueOptions: typeMeta.isPicklist
                ? (meta.picklistValues || [])
                : typeMeta.isBoolean ? BOOLEAN_OPTIONS : [],
            valueHidden: false,
            errors: {}
        });
        this._syncFilterRows();
    }

    handleOperatorChange(event) {
        const rowKey = event.target.dataset.key;
        const operator = event.detail.value;
        const noValue = operator === 'IS_NULL' || operator === 'IS_NOT_NULL';

        const existing = this._filterRowMap.get(rowKey) || {};
        this._filterRowMap.set(rowKey, {
            ...existing,
            operator,
            value: noValue ? '' : existing.value,
            valueHidden: noValue,
            errors: { ...existing.errors, operator: undefined, value: undefined }
        });
        this._syncFilterRows();
    }

    handleValueChange(event) {
        const rowKey = event.target.dataset.key;
        const value = event.target.value;

        const existing = this._filterRowMap.get(rowKey) || {};
        this._filterRowMap.set(rowKey, {
            ...existing,
            value,
            errors: { ...existing.errors, value: undefined }
        });
        this._syncFilterRows();
    }

    handlePicklistValueChange(event) {
        const rowKey = event.target.dataset.key;
        const value = event.detail.value;

        const existing = this._filterRowMap.get(rowKey) || {};
        this._filterRowMap.set(rowKey, {
            ...existing,
            value,
            errors: { ...existing.errors, value: undefined }
        });
        this._syncFilterRows();
    }

    // ─── Computed getters ──────────────────────────────────────────────────────
    get enrichedFilterRows() {
        return this.filterRows.map((row, index) => ({
            ...row,
            rowIndex: index + 1,
            showDropdown: !row.valueHidden && !!row.operator && (row.isPicklist || row.isBoolean),
            showDateInput: !row.valueHidden && !!row.operator && row.isDate,
            showDateTimeInput: !row.valueHidden && !!row.operator && row.isDateTime,
            showNumberInput: !row.valueHidden && !!row.operator && row.isNumber,
            showTextInput: !row.valueHidden && !!row.operator
                && !row.isPicklist && !row.isBoolean
                && !row.isDate && !row.isDateTime && !row.isNumber,
            fieldError: row.errors && row.errors.fieldName,
            operatorError: row.errors && row.errors.operator,
            valueError: row.errors && row.errors.value,
            operatorDisabled: !row.fieldName
        }));
    }

    get filterLogicPlaceholder() {
        const n = this._filterRowMap.size;
        if (n === 0) return 'Add conditions above first';
        if (n === 1) return 'e.g. 1';
        if (n === 2) return 'e.g. 1 AND 2  (leave blank for AND)';
        return `e.g. 1 AND (2 OR 3)  (leave blank to AND all ${n} conditions)`;
    }

    get hasFilterLogicError() { return !!this.filterLogicError; }

    // ─── Build filters for Apex ────────────────────────────────────────────────
    // CRITICAL: Read directly from _filterRowMap (source of truth), NOT filterRows array
    buildFilters() {
        const result = [];
        for (const row of this._filterRowMap.values()) {
            const hasValue = row.value !== null && row.value !== undefined && String(row.value).trim() !== '';
            const noValueNeeded = row.operator === 'IS_NULL' || row.operator === 'IS_NOT_NULL';

            if (row.fieldName && row.operator && (hasValue || noValueNeeded)) {
                result.push({
                    fieldName: row.fieldName,
                    operator: row.operator,
                    value: row.value || ''
                });
            }
        }
        console.log('[MassDelete] buildFilters =>', JSON.stringify(result));
        return result;
    }

    // ─── Search ────────────────────────────────────────────────────────────────
    async handleSearch() {
        this.isSearching = true;
        this.currentOffset = 0;

        const filters = this.buildFilters();
        const filterLogic = (this.filterLogic || '').trim() || null;

        console.log('[MassDelete] handleSearch filters =>', JSON.stringify(filters));
        console.log('[MassDelete] handleSearch filterLogic =>', filterLogic);

        try {
            const result = await getRecords({
                objectApiName: this.selectedObject,
                filters: filters,
                filterLogic: filterLogic,
                selectedColumns: this.selectedColumns,
                pageOffset: 0
            });

            this.columns = result.columns.map(f => ({ label: f, fieldName: f, type: 'text' }));
            this.records = this.mapRecords(result.records);
            this.selectedRecordIds = [];
            this.hasMoreRecords = result.records.length === PAGE_SIZE;
            this.currentOffset = PAGE_SIZE;

        } catch (error) {
            this.showToast('Error', this.extractError(error), 'error');
        } finally {
            this.isSearching = false;
        }
    }

    async handleLoadMore() {
        this.isLoadingMore = true;
        try {
            const result = await getRecords({
                objectApiName: this.selectedObject,
                filters: this.buildFilters(),
                filterLogic: (this.filterLogic || '').trim() || null,
                selectedColumns: this.selectedColumns,
                pageOffset: this.currentOffset
            });
            this.records = [...this.records, ...this.mapRecords(result.records)];
            this.hasMoreRecords = result.records.length === PAGE_SIZE;
            this.currentOffset += PAGE_SIZE;
        } catch (error) {
            this.showToast('Error', this.extractError(error), 'error');
        } finally {
            this.isLoadingMore = false;
        }
    }

    mapRecords(rawRecords) {
        return rawRecords.map(row => {
            const record = { Id: row.recordId };
            Object.keys(row.values).forEach(key => { record[key] = row.values[key]; });
            return record;
        });
    }

    handleRowSelection(event) {
        this.selectedRecordIds = event.detail.selectedRows.map(row => row.Id);
    }

    get isDeleteDisabled() {
        return !this.selectedRecordIds || this.selectedRecordIds.length === 0;
    }

    // ─── Delete ────────────────────────────────────────────────────────────────
    handleDelete() {
        if (this.isDeleteDisabled) {
            this.showToast('Warning', 'Please select records first', 'warning');
            return;
        }
        this.showDeleteModal = true;
    }

    handleCancelDelete() { this.showDeleteModal = false; }

    async handleConfirmDelete() {
        this.isDeleting = true;
        try {
            const result = await deleteRecords({
                objectApiName: this.selectedObject,
                recordIds: this.selectedRecordIds,
                filtersUsed: this.buildFilters(),
                filterLogic: (this.filterLogic || '').trim() || null
            });
            this.showToast('Success', result, 'success');
            this.showDeleteModal = false;
            await this.handleSearch();
        } catch (error) {
            this.showToast('Error', this.extractError(error), 'error');
        } finally {
            this.isDeleting = false;
        }
    }

    // ─── CSV Export ────────────────────────────────────────────────────────────
    async handleExportCSV() {
        if (!this.selectedRecordIds || this.selectedRecordIds.length === 0) {
            this.showToast('Warning', 'Please select records to export', 'warning');
            return;
        }
        try {
            const result = await getRecordsForExport({
                objectApiName: this.selectedObject,
                recordIds: this.selectedRecordIds
            });
            if (!result.records || result.records.length === 0) {
                this.showToast('Warning', 'No records found to export', 'warning');
                return;
            }
            const headerRow = ['Id', ...result.columns];
            const csvRows = [headerRow.join(',')];
            result.records.forEach(row => {
                const record = { Id: row.recordId, ...row.values };
                const csvRow = headerRow.map(field => {
                    let val = record[field] ?? '';
                    val = String(val).replace(/"/g, '""');
                    if (val.includes(',') || val.includes('"') || val.includes('\n')) val = `"${val}"`;
                    return val;
                });
                csvRows.push(csvRow.join(','));
            });
            const blob = new Blob([csvRows.join('\n')], { type: 'application/octet-stream' });
            const url = window.URL.createObjectURL(blob);
            const link = document.createElement('a');
            link.href = url;
            link.download = (this.selectedObject || 'records') + '_backup_' + Date.now() + '.csv';
            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);
            window.URL.revokeObjectURL(url);
            this.showToast('Success', `${result.records.length} record(s) exported`, 'success');
        } catch (error) {
            this.showToast('Error', this.extractError(error), 'error');
        }
    }

    // ─── Utilities ─────────────────────────────────────────────────────────────
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
    extractError(error) {
        if (error?.body?.message) return error.body.message;
        return 'An unexpected error occurred';
    }
}