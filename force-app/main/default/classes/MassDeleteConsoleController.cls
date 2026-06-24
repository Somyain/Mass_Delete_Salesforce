public with sharing class MassDeleteConsoleController {

    private static Set<String> SYSTEM_FIELDS_TO_HIDE = new Set<String>{
        'isdeleted', 'masterrecordid', 'lastvieweddate', 'lastreferenceddate',
        'systemmodstamp', 'jigsaw', 'jigsawcompanyid', 'photourl', 'cleanstatus',
        'connectionreceivedid', 'connectionsentid', 'lastactivitydate',
        'isconvertedaccount', 'iscustomerportal', 'isbuyer', 'ispartner',
        'isleaderboard', 'isescalated', 'iswon', 'isclosed'
    };

    @AuraEnabled(cacheable=true)
    public static List<MassDeleteModels.ObjectInfo> getAccessibleObjects() {
        List<MassDeleteModels.ObjectInfo> result = new List<MassDeleteModels.ObjectInfo>();
        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();

        for (String key : globalDescribe.keySet()) {
            Schema.DescribeSObjectResult d = globalDescribe.get(key).getDescribe();
            if (d.isQueryable() && d.isAccessible() && d.isDeletable()
                && !d.isCustomSetting()
                && !d.getName().endsWith('Share')
                && !d.getName().endsWith('History')
                && !d.getName().endsWith('Feed')
                && !d.getName().endsWith('ChangeEvent')) {

                MassDeleteModels.ObjectInfo info = new MassDeleteModels.ObjectInfo();
                info.apiName = d.getName();
                info.label   = d.getLabel();
                result.add(info);
            }
        }
        result.sort(new MassDeleteComparators.ObjectInfoComparator());
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static List<MassDeleteModels.FieldInfo> getObjectFields(String objectApiName) {
        List<MassDeleteModels.FieldInfo> result = new List<MassDeleteModels.FieldInfo>();
        if (String.isBlank(objectApiName)) return result;

        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey(objectApiName)) return result;

        Schema.DescribeSObjectResult objDescribe = globalDescribe.get(objectApiName).getDescribe();
        Map<String, Schema.SObjectField> fields   = objDescribe.fields.getMap();

        for (String fieldName : fields.keySet()) {
            if (SYSTEM_FIELDS_TO_HIDE.contains(fieldName.toLowerCase())) continue;

            Schema.DescribeFieldResult fd = fields.get(fieldName).getDescribe();
            if (!fd.isAccessible() || !fd.isFilterable()) continue;
            if (fd.getType() == Schema.DisplayType.ADDRESS || fd.getType() == Schema.DisplayType.LOCATION) { continue; }

            MassDeleteModels.FieldInfo info = new MassDeleteModels.FieldInfo();
            info.apiName = fd.getName();
            info.label = fd.getLabel();
            info.dataType = String.valueOf(fd.getType());

            Boolean isPicklist  = fd.getType() == Schema.DisplayType.PICKLIST || fd.getType() == Schema.DisplayType.MULTIPICKLIST;
            info.isPicklist = isPicklist;
            info.picklistValues = new List<MassDeleteModels.PicklistValueInfo>();

            if (isPicklist) {
                for (Schema.PicklistEntry entry : fd.getPicklistValues()) {
                    if (entry.isActive()) {
                        MassDeleteModels.PicklistValueInfo pv = new MassDeleteModels.PicklistValueInfo();
                        pv.label = entry.getLabel();
                        pv.value = entry.getValue();
                        info.picklistValues.add(pv);
                    }
                }
            }
            result.add(info);
        }
        result.sort(new MassDeleteComparators.FieldInfoComparator());
        return result;
    }

    @AuraEnabled
    public static MassDeleteModels.SearchResult getRecords(
        String objectApiName,
        List<MassDeleteModels.FilterCondition> filters,
        String filterLogic,
        List<String> selectedColumns,
        Integer pageOffset
    ) {
        MassDeleteModels.SearchResult result = new MassDeleteModels.SearchResult();
        result.columns = new List<String>();
        result.records = new List<MassDeleteModels.RecordRow>();
        if (String.isBlank(objectApiName)) return result;

        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey(objectApiName)) return result;

        Schema.DescribeSObjectResult objDescribe = globalDescribe.get(objectApiName).getDescribe();
        Map<String, Schema.SObjectField> fieldMap = objDescribe.fields.getMap();
        List<String> finalFields = new List<String>();
        if (selectedColumns != null && !selectedColumns.isEmpty()) {
            for (String fieldName : selectedColumns) {
                if (fieldMap.containsKey(fieldName.toLowerCase()) && fieldMap.get(fieldName.toLowerCase()).getDescribe().isAccessible()) {
                    finalFields.add(fieldName);
                }
            }
        }

        if (finalFields.isEmpty()) {
            List<String> priorityFields = new List<String>{ 'Name', 'CreatedDate', 'LastModifiedDate', 'OwnerId' };
            for (String pf : priorityFields) {
                if (fieldMap.containsKey(pf)) {
                    Schema.DescribeFieldResult fd = fieldMap.get(pf).getDescribe();
                    if (fd.isAccessible() && fd.isFilterable() && finalFields.size() < 5) {
                        finalFields.add(pf);
                    }
                }
            }
            for (String fieldName : fieldMap.keySet()) {
                if (fieldName.equalsIgnoreCase('Id')) continue;
                Boolean alreadyAdded = false;
                for(String existingField : finalFields){
                    if(existingField.equalsIgnoreCase(fieldName)){
                        alreadyAdded = true;
                        break;
                    }
                }
                if(alreadyAdded) continue;
                if (SYSTEM_FIELDS_TO_HIDE.contains(fieldName.toLowerCase())) continue;
                Schema.DescribeFieldResult fd = fieldMap.get(fieldName).getDescribe();
                if (fd.isAccessible() && fd.isFilterable() && finalFields.size() < 5) {
                    finalFields.add(fieldName);
                }
            }
        }
        result.columns.addAll(finalFields);

        List<String> queryFields = new List<String>{ 'Id' };
        
        for(String fieldName : finalFields){
            if(fieldName != 'Id' && !queryFields.contains(fieldName)){
                queryFields.add(fieldName);
            }
        }
        
        String soql =
            'SELECT ' + String.join(queryFields, ',') +
            ' FROM ' + objectApiName;

        List<String> whereParts = MassDeleteQueryHelper.buildWhereParts(filters, fieldMap);
        if (!whereParts.isEmpty()) {
            // Server-side validation of filter logic (safety net; LWC validates first)
            if (String.isNotBlank(filterLogic)) {
                List<String> logicErrors =
                    MassDeleteFilterLogicParser.validate(filterLogic, whereParts.size());
                if (!logicErrors.isEmpty()) {
                    String msg = 'Invalid Filter Logic: ' + String.join(logicErrors, '; ');
                    AuraHandledException ahe = new AuraHandledException(msg);
                    ahe.setMessage(msg);
                    throw ahe;
                }
            }
            String whereClause = MassDeleteQueryHelper.buildWhereFromLogic(whereParts, filterLogic);
            soql += ' WHERE ' + whereClause;
        }

        Integer pageSize  = 50;
        Integer offsetVal = pageOffset != null ? pageOffset : 0;
        soql += ' ORDER BY Id LIMIT ' + pageSize + ' OFFSET ' + offsetVal;
        List<SObject> records;
        try {
            records = Database.query(soql, AccessLevel.USER_MODE);
        } catch (System.NoAccessException nae) {
            throw new AuraHandledException(
                'You do not have permission to access some fields on ' + objectApiName + '.');
        } catch (Exception e) {        
            throw e;
        }

        for (SObject record : records) {
            MassDeleteModels.RecordRow row = new MassDeleteModels.RecordRow();
            row.recordId = (Id) record.get('Id');
            row.values = new Map<String, Object>();
            for (String fieldName : finalFields) {
                row.values.put(fieldName, record.get(fieldName));
            }
            result.records.add(row);
        }
        return result;
    }

    @AuraEnabled
    public static String deleteRecords(
        String objectApiName,
        List<Id> recordIds,
        List<MassDeleteModels.FilterCondition> filtersUsed,
        String filterLogic
    ) {
        if (recordIds == null || recordIds.isEmpty()) return 'No records selected';

        Database.DeleteResult[] results;
        try {
            results = Database.delete(recordIds, false, AccessLevel.USER_MODE);
        } catch (System.NoAccessException nae) {
            return 'Error: You do not have permission to delete ' + objectApiName + ' records.';
        }

        Integer success = 0;
        Integer failed = 0;
        List<String> errorMessages = new List<String>();

        for (Database.DeleteResult dr : results) {
            if (dr.isSuccess()) {
                success++;
            } else {
                failed++;
                for (Database.Error err : dr.getErrors()) {
                    errorMessages.add(err.getMessage());
                }
            }
        }

        try {
            String filterText = '';
            if (filtersUsed != null && !filtersUsed.isEmpty()) {
                // Build numbered condition list for audit readability
                List<String> conditionLines = new List<String>();
                for (Integer i = 0; i < filtersUsed.size(); i++) {
                    MassDeleteModels.FilterCondition f = filtersUsed[i];
                    conditionLines.add(
                        (i + 1) + ': ' + f.fieldName
                        + ' ' + f.operator
                        + ' ' + (String.isBlank(f.value) ? '(empty)' : f.value)
                    );
                }
                filterText = String.join(conditionLines, '\n');
                // Append the logic expression (or note the default)
                filterText += '\nFilter Logic: '
                    + (String.isNotBlank(filterLogic)
                        ? filterLogic
                        : '(All conditions joined with AND)');
            } else {
                filterText = 'No filters applied';
            }

            Mass_Delete_Log__c logRecord       = new Mass_Delete_Log__c();
            logRecord.Object_API_Name__c       = objectApiName;
            logRecord.Record_Count__c          = recordIds.size();
            logRecord.Success_Count__c         = success;
            logRecord.Failed_Count__c          = failed;
            logRecord.Filter_Criteria__c       = filterText;
            if (!errorMessages.isEmpty()) {
                logRecord.Failed_Reason__c     = String.join(errorMessages, '\n');
            }
            insert logRecord;
        } catch (Exception logError) {
            System.debug('Audit log creation failed: ' + logError.getMessage());
        }

        String resultMsg = 'Deleted: ' + success + ', Failed: ' + failed;
        if (failed > 0 && !errorMessages.isEmpty()) {
            resultMsg += '. Reason: ' + errorMessages[0];
        }
        return resultMsg;
    }

    @AuraEnabled
    public static MassDeleteModels.SearchResult getRecordsForExport(String objectApiName, List<Id> recordIds) {
        MassDeleteModels.SearchResult result = new MassDeleteModels.SearchResult();
        result.columns = new List<String>();
        result.records = new List<MassDeleteModels.RecordRow>();

        if (String.isBlank(objectApiName) || recordIds == null || recordIds.isEmpty()) {
            return result;
        }

        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey(objectApiName)) return result;

        Schema.DescribeSObjectResult objDescribe  = globalDescribe.get(objectApiName).getDescribe();
        Map<String, Schema.SObjectField> fieldMap = objDescribe.fields.getMap();

        List<String> allFields = new List<String>();
        for (String fieldName : fieldMap.keySet()) {
            if (fieldMap.get(fieldName).getDescribe().isAccessible()) {
                allFields.add(fieldName);
            }
        }
        result.columns.addAll(allFields);
        String soql = 'SELECT ' + String.join(allFields, ',') + ' FROM ' + objectApiName + ' WHERE Id IN :recordIds';
        List<SObject> records;
        try {
            records = Database.query(soql, AccessLevel.USER_MODE);
        } catch (System.NoAccessException nae) {
            throw new AuraHandledException(
                'You do not have permission to access some fields on ' + objectApiName + '.');
        } catch (Exception e) {
            throw new AuraHandledException('Export failed: ' + e.getMessage());
        }

        for (SObject record : records) {
            MassDeleteModels.RecordRow row = new MassDeleteModels.RecordRow();
            row.recordId  = (Id) record.get('Id');
            row.values    = new Map<String, Object>();
            for (String fieldName : allFields) {
                row.values.put(fieldName, record.get(fieldName));
            }
            result.records.add(row);
        }
        return result;
    }
}