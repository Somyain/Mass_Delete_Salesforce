@isTest
private class MassDeleteModelsTest {

    @isTest
    static void testObjectInfo() {
        MassDeleteModels.ObjectInfo info = new MassDeleteModels.ObjectInfo();
        info.apiName = 'Account';
        info.label = 'Account';

        System.assertEquals('Account', info.apiName);
        System.assertEquals('Account', info.label);
    }

    @isTest
    static void testFieldInfo() {
        MassDeleteModels.FieldInfo info = new MassDeleteModels.FieldInfo();
        info.apiName = 'Industry';
        info.label = 'Industry';
        info.dataType = 'PICKLIST';
        info.isPicklist = true;
        info.picklistValues = new List<MassDeleteModels.PicklistValueInfo>();

        System.assertEquals('Industry', info.apiName);
        System.assertEquals(true, info.isPicklist);
        System.assertEquals(0, info.picklistValues.size());
    }

    @isTest
    static void testPicklistValueInfo() {
        MassDeleteModels.PicklistValueInfo pv = new MassDeleteModels.PicklistValueInfo();
        pv.label = 'Banking';
        pv.value = 'Banking';

        System.assertEquals('Banking', pv.label);
        System.assertEquals('Banking', pv.value);
    }

    @isTest
    static void testRecordRow() {
        MassDeleteModels.RecordRow row = new MassDeleteModels.RecordRow();
        row.recordId = null;
        row.values = new Map<String, Object>{ 'Name' => 'Test' };

        System.assertEquals('Test', row.values.get('Name'));
    }

    @isTest
    static void testSearchResult() {
        MassDeleteModels.SearchResult result = new MassDeleteModels.SearchResult();
        result.columns = new List<String>{ 'Name' };
        result.records = new List<MassDeleteModels.RecordRow>();

        System.assertEquals(1, result.columns.size());
        System.assertEquals(0, result.records.size());
    }

    @isTest
    static void testFilterCondition() {
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = '=';
        f.value = 'Acme';

        System.assertEquals('Name', f.fieldName);
        System.assertEquals('=', f.operator);
        System.assertEquals('Acme', f.value);
    }
}