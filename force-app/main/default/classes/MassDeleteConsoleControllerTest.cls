@isTest
private class MassDeleteConsoleControllerTest {

    @TestSetup
    static void makeData() {
        List<Account> accs = new List<Account>();
        for (Integer i = 0; i < 10; i++) {
            accs.add(new Account(
                Name              = 'Test Account ' + i,
                AnnualRevenue     = i * 1000,
                NumberOfEmployees = i * 10,
                Type              = 'Customer - Direct'
            ));
        }
        insert accs;
    }

    // ── getAccessibleObjects ───────────────────────────────────────────────

    @isTest
    static void testGetAccessibleObjects() {
        Test.startTest();
        List<MassDeleteModels.ObjectInfo> result = MassDeleteConsoleController.getAccessibleObjects();
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Should return objects');
        for (MassDeleteModels.ObjectInfo obj : result) {
            System.assertNotEquals(null, obj.apiName);
            System.assertNotEquals(null, obj.label);
        }
    }

    // ── getObjectFields ────────────────────────────────────────────────────

    @isTest
    static void testGetObjectFields_Account() {
        Test.startTest();
        List<MassDeleteModels.FieldInfo> fields = MassDeleteConsoleController.getObjectFields('Account');
        Test.stopTest();

        System.assertNotEquals(0, fields.size(), 'Account should have fields');

        Boolean foundPicklist = false;
        for (MassDeleteModels.FieldInfo f : fields) {
            if (f.apiName == 'Type') {
                foundPicklist = true;
                System.assertEquals(true, f.isPicklist);
                System.assertNotEquals(0, f.picklistValues.size());
            }
        }
        System.assert(foundPicklist, 'Should find Type field with picklist values');
    }

    @isTest
    static void testGetObjectFields_Blank() {
        Test.startTest();
        List<MassDeleteModels.FieldInfo> fields = MassDeleteConsoleController.getObjectFields('');
        Test.stopTest();
        System.assertEquals(0, fields.size());
    }

    @isTest
    static void testGetObjectFields_Invalid() {
        Test.startTest();
        List<MassDeleteModels.FieldInfo> fields = MassDeleteConsoleController.getObjectFields('NonExistent__xyz');
        Test.stopTest();
        System.assertEquals(0, fields.size());
    }

    // ── getRecords ─────────────────────────────────────────────────────────

    @isTest
    static void testGetRecords_NoFilterDefaultColumns() {
        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account', null, null, null, null
        );
        Test.stopTest();
        System.assertNotEquals(0, result.records.size(), 'Should return accounts with default columns');
    }

    @isTest
    static void testGetRecords_WithSelectedColumns() {
        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account', null, null, new List<String>{ 'Name', 'NotARealField__x' }, 0
        );
        Test.stopTest();
        System.assertEquals(1, result.columns.size(), 'Invalid column should be filtered, only Name remains');
    }

    @isTest
    static void testGetRecords_WithLikeFilter() {
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator  = 'LIKE';
        f.value     = 'Test';

        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account',
            new List<MassDeleteModels.FilterCondition>{ f },
            null,
            new List<String>{ 'Name' },
            0
        );
        Test.stopTest();

        System.assertNotEquals(0, result.records.size(), 'LIKE filter should return matching accounts');
    }

    @isTest
    static void testGetRecords_WithTwoFilters_AndLogic() {
        MassDeleteModels.FilterCondition f1 = new MassDeleteModels.FilterCondition();
        f1.fieldName = 'AnnualRevenue';
        f1.operator  = '>=';
        f1.value     = '8000';

        MassDeleteModels.FilterCondition f2 = new MassDeleteModels.FilterCondition();
        f2.fieldName = 'Type';
        f2.operator  = '=';
        f2.value     = 'Customer - Direct';

        Test.startTest();
        // filterLogic null → default AND
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account',
            new List<MassDeleteModels.FilterCondition>{ f1, f2 },
            null,
            new List<String>{ 'Name', 'AnnualRevenue', 'Type' },
            0
        );
        Test.stopTest();

        // Revenue >= 8000 AND Type = Customer - Direct
        // Test data: i=8 → revenue 8000, i=9 → revenue 9000, both Type = Customer - Direct
        System.assertNotEquals(0, result.records.size(), 'AND logic should return matching records');
    }

    @isTest
    static void testGetRecords_WithTwoFilters_OrLogic() {
        MassDeleteModels.FilterCondition f1 = new MassDeleteModels.FilterCondition();
        f1.fieldName = 'AnnualRevenue';
        f1.operator  = '>=';
        f1.value     = '9000';

        MassDeleteModels.FilterCondition f2 = new MassDeleteModels.FilterCondition();
        f2.fieldName = 'NumberOfEmployees';
        f2.operator  = '=';
        f2.value     = '0';

        Test.startTest();
        // filterLogic "1 OR 2" → OR join
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account',
            new List<MassDeleteModels.FilterCondition>{ f1, f2 },
            '1 OR 2',
            new List<String>{ 'Name', 'AnnualRevenue', 'NumberOfEmployees' },
            0
        );
        Test.stopTest();

        // Revenue >= 9000 (i=9) OR Employees = 0 (i=0) → at least 2 records
        System.assert(result.records.size() >= 2, 'OR logic should return records matching either condition');
    }

    @isTest
    static void testGetRecords_WithFilterLogic_Grouped() {
        MassDeleteModels.FilterCondition f1 = new MassDeleteModels.FilterCondition();
        f1.fieldName = 'Name';
        f1.operator  = 'LIKE';
        f1.value     = 'Test Account 9';

        MassDeleteModels.FilterCondition f2 = new MassDeleteModels.FilterCondition();
        f2.fieldName = 'AnnualRevenue';
        f2.operator  = '>=';
        f2.value     = '9000';

        MassDeleteModels.FilterCondition f3 = new MassDeleteModels.FilterCondition();
        f3.fieldName = 'Type';
        f3.operator  = '=';
        f3.value     = 'Customer - Direct';

        Test.startTest();
        // "(1 OR 2) AND 3"
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account',
            new List<MassDeleteModels.FilterCondition>{ f1, f2, f3 },
            '(1 OR 2) AND 3',
            new List<String>{ 'Name', 'AnnualRevenue', 'Type' },
            0
        );
        Test.stopTest();

        System.assertNotEquals(0, result.records.size(), 'Grouped logic should return matching records');
    }

    @isTest
    static void testGetRecords_InvalidFilterLogic_ThrowsError() {
        MassDeleteModels.FilterCondition f1 = new MassDeleteModels.FilterCondition();
        f1.fieldName = 'Name';
        f1.operator  = 'LIKE';
        f1.value     = 'Test';

        MassDeleteModels.FilterCondition f2 = new MassDeleteModels.FilterCondition();
        f2.fieldName = 'Type';
        f2.operator  = '=';
        f2.value     = 'Customer - Direct';

        Test.startTest();
        try {
            MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
                'Account',
                new List<MassDeleteModels.FilterCondition>{ f1, f2 },
                '1 AND AND 2',   // invalid logic
                new List<String>{ 'Name' },
                0
            );
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Invalid Filter Logic'), 'Should mention Invalid Filter Logic');
        }
        Test.stopTest();
    }

    @isTest
    static void testGetRecords_IsNullFilter() {
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'AnnualRevenue';
        f.operator  = 'IS_NULL';
        f.value     = '';

        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account',
            new List<MassDeleteModels.FilterCondition>{ f },
            null,
            new List<String>{ 'Name', 'AnnualRevenue' },
            0
        );
        Test.stopTest();

        // All test accounts have AnnualRevenue set, so 0 records expected
        System.assertEquals(0, result.records.size(), 'IS_NULL should return 0 since all have revenue');
    }

    @isTest
    static void testGetRecords_Pagination() {
        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords(
            'Account', null, null, new List<String>{ 'Name' }, 5
        );
        Test.stopTest();
        // 10 total, offset 5 → 5 remaining
        System.assertEquals(5, result.records.size(), 'Pagination offset should work');
    }

    @isTest
    static void testGetRecords_BlankObject() {
        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords('', null, null, null, 0);
        Test.stopTest();
        System.assertEquals(0, result.records.size());
    }

    @isTest
    static void testGetRecords_InvalidObject() {
        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecords('Bogus__x', null, null, null, 0);
        Test.stopTest();
        System.assertEquals(0, result.records.size());
    }

    // ── deleteRecords ──────────────────────────────────────────────────────

    @isTest
    static void testDeleteRecords_Success() {
        List<Account> accs = [SELECT Id FROM Account LIMIT 3];
        List<Id> ids = new List<Id>();
        for (Account a : accs) ids.add(a.Id);

        MassDeleteModels.FilterCondition f1 = new MassDeleteModels.FilterCondition();
        f1.fieldName = 'Name';
        f1.operator  = 'LIKE';
        f1.value     = 'Test';

        MassDeleteModels.FilterCondition f2 = new MassDeleteModels.FilterCondition();
        f2.fieldName = 'Type';
        f2.operator  = '=';
        f2.value     = 'Customer - Direct';

        Test.startTest();
        String result = MassDeleteConsoleController.deleteRecords(
            'Account',
            ids,
            new List<MassDeleteModels.FilterCondition>{ f1, f2 },
            null   // filterLogic null → AND
        );
        Test.stopTest();

        System.assert(result.contains('Deleted: 3'), 'Should report 3 deletions');

        List<Mass_Delete_Log__c> logs = [SELECT Id, Object_API_Name__c, Filter_Criteria__c FROM Mass_Delete_Log__c];
        System.assertEquals(1, logs.size(), 'Audit log should be created');
        System.assert(logs[0].Filter_Criteria__c.contains('Name'), 'Filter criteria should contain field name');
    }

    @isTest
    static void testDeleteRecords_WithFilterLogic() {
        List<Account> accs = [SELECT Id FROM Account LIMIT 2];
        List<Id> ids = new List<Id>();
        for (Account a : accs) ids.add(a.Id);

        MassDeleteModels.FilterCondition f1 = new MassDeleteModels.FilterCondition();
        f1.fieldName = 'Name';
        f1.operator  = 'LIKE';
        f1.value     = 'Test';

        MassDeleteModels.FilterCondition f2 = new MassDeleteModels.FilterCondition();
        f2.fieldName = 'Type';
        f2.operator  = '=';
        f2.value     = 'Customer - Direct';

        Test.startTest();
        String result = MassDeleteConsoleController.deleteRecords(
            'Account',
            ids,
            new List<MassDeleteModels.FilterCondition>{ f1, f2 },
            '1 OR 2'
        );
        Test.stopTest();

        System.assert(result.contains('Deleted: 2'));

        List<Mass_Delete_Log__c> logs = [SELECT Filter_Criteria__c FROM Mass_Delete_Log__c];
        System.assert(logs[0].Filter_Criteria__c.contains('1 OR 2'), 'Filter logic should be logged');
    }

    @isTest
    static void testDeleteRecords_EmptyList() {
        Test.startTest();
        String result = MassDeleteConsoleController.deleteRecords('Account', new List<Id>(), null, null);
        Test.stopTest();
        System.assertEquals('No records selected', result);
    }

    @isTest
    static void testDeleteRecords_NoFilters() {
        List<Account> accs = [SELECT Id FROM Account LIMIT 1];
        List<Id> ids = new List<Id>{ accs[0].Id };

        Test.startTest();
        String result = MassDeleteConsoleController.deleteRecords('Account', ids, null, null);
        Test.stopTest();

        System.assert(result.contains('Deleted: 1'));

        List<Mass_Delete_Log__c> logs = [SELECT Filter_Criteria__c FROM Mass_Delete_Log__c];
        System.assertEquals('No filters applied', logs[0].Filter_Criteria__c);
    }

    @isTest
    static void testDeleteRecords_PartialFailure() {
        Account blockedAcc = new Account(Name = 'Blocked Account');
        insert blockedAcc;

        Opportunity opp = new Opportunity(
            Name      = 'Blocking Opp',
            AccountId = blockedAcc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today()
        );
        insert opp;

        Account deletableAcc = [SELECT Id FROM Account WHERE Name = 'Test Account 0' LIMIT 1];
        List<Id> ids = new List<Id>{ blockedAcc.Id, deletableAcc.Id };

        Test.startTest();
        String result = MassDeleteConsoleController.deleteRecords('Account', ids, null, null);
        Test.stopTest();

        System.assert(result.contains('Deleted: 1'), 'One should succeed');
        System.assert(result.contains('Failed: 1'),  'One should fail');
        System.assert(result.contains('Reason:'),    'Should include failure reason');
    }

    // ── getRecordsForExport ────────────────────────────────────────────────

    @isTest
    static void testGetRecordsForExport_Success() {
        List<Account> accs = [SELECT Id FROM Account LIMIT 2];
        List<Id> ids = new List<Id>();
        for (Account a : accs) ids.add(a.Id);

        Test.startTest();
        MassDeleteModels.SearchResult result = MassDeleteConsoleController.getRecordsForExport('Account', ids);
        Test.stopTest();

        System.assertEquals(2, result.records.size());
        System.assertNotEquals(0, result.columns.size());
    }

    @isTest
    static void testGetRecordsForExport_BlankInputs() {
        Test.startTest();
        MassDeleteModels.SearchResult r1 = MassDeleteConsoleController.getRecordsForExport('', new List<Id>());
        MassDeleteModels.SearchResult r2 = MassDeleteConsoleController.getRecordsForExport('Account', null);
        MassDeleteModels.SearchResult r3 = MassDeleteConsoleController.getRecordsForExport('Bogus__x', new List<Id>());
        Test.stopTest();

        System.assertEquals(0, r1.records.size());
        System.assertEquals(0, r2.records.size());
        System.assertEquals(0, r3.records.size());
    }
}