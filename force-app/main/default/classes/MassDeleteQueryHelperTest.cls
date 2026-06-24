@isTest
private class MassDeleteQueryHelperTest {

    @TestSetup
    static void makeData() {
        List<Account> accs = new List<Account>();
        for (Integer i = 0; i < 5; i++) {
            accs.add(new Account(
                Name = 'Test Account ' + i,
                AnnualRevenue = i * 1000,
                Type = 'Customer - Direct'
            ));
        }
        insert accs;
    }

    @isTest
    static void testBuildWhereParts_BlankFieldName() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = '';
        f.operator = '=';
        f.value = 'x';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_BlankOperator() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = '';
        f.value = 'x';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_FieldNotInMap() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'DoesNotExist__x';
        f.operator = '=';
        f.value = 'x';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_IsNull() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = 'IS_NULL';
        f.value = '';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(parts[0].contains('= null'));
    }

    @isTest
    static void testBuildWhereParts_IsNotNull() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = 'IS_NOT_NULL';
        f.value = '';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(parts[0].contains('!= null'));
    }

    @isTest
    static void testBuildWhereParts_BlankValueSkipped() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = '=';
        f.value = '';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_InvalidOperatorRejected() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = 'DROP TABLE';
        f.value = 'x';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_BooleanTrue() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'IsCustomerPortal';
        f.operator = '=true';
        f.value = 'true';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(parts[0].contains('= true'));
    }

    @isTest
    static void testBuildWhereParts_BooleanFalse() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'IsCustomerPortal';
        f.operator = '=false';
        f.value = 'false';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(parts[0].contains('= false'));
    }

    @isTest
    static void testBuildWhereParts_NumberValid() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'AnnualRevenue';
        f.operator = '>=';
        f.value = '5000';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(!parts[0].contains('\'5000\''));
    }

    @isTest
    static void testBuildWhereParts_NumberInvalidSkipped() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'AnnualRevenue';
        f.operator = '>=';
        f.value = 'not-a-number';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_DateValid() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'LastActivityDate';
        f.operator = '>';
        f.value = '2024-01-01';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(!parts[0].contains('\'2024-01-01\''));
    }

    @isTest
    static void testBuildWhereParts_DateInvalidSkipped() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'LastActivityDate';
        f.operator = '>';
        f.value = 'not-a-date';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_DatetimeValid() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'CreatedDate';
        f.operator = '>';
        f.value = '2024-01-01';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
    }

    @isTest
    static void testBuildWhereParts_DatetimeInvalidSkipped() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'CreatedDate';
        f.operator = '>';
        f.value = 'garbage';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_PicklistEquals() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Type';
        f.operator = '=';
        f.value = 'Customer - Direct';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(parts[0].contains('\'Customer - Direct\''));
    }

    @isTest
    static void testBuildWhereParts_PicklistNotEquals() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Type';
        f.operator = '!=';
        f.value = 'Prospect';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
    }

    @isTest
    static void testBuildWhereParts_PicklistLikeRejected() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Type';
        f.operator = 'LIKE';
        f.value = 'Customer';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_ReferenceEquals() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'OwnerId';
        f.operator = '=';
        f.value = UserInfo.getUserId();

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
    }

    @isTest
    static void testBuildWhereParts_ReferenceInvalidOperatorRejected() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'OwnerId';
        f.operator = '>';
        f.value = UserInfo.getUserId();

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testBuildWhereParts_TextLike() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = 'LIKE';
        f.value = 'Test';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(parts[0].contains('LIKE'));
        System.assert(parts[0].contains('%Test%'));
    }

    @isTest
    static void testBuildWhereParts_TextEquals() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        MassDeleteModels.FilterCondition f = new MassDeleteModels.FilterCondition();
        f.fieldName = 'Name';
        f.operator = '=';
        f.value = 'Acme';

        List<String> parts = MassDeleteQueryHelper.buildWhereParts(
            new List<MassDeleteModels.FilterCondition>{ f }, fieldMap
        );
        System.assertEquals(1, parts.size());
        System.assert(parts[0].contains('\'Acme\''));
    }

    @isTest
    static void testBuildWhereParts_NullFilters() {
        Map<String, Schema.SObjectField> fieldMap = Schema.SObjectType.Account.fields.getMap();
        List<String> parts = MassDeleteQueryHelper.buildWhereParts(null, fieldMap);
        System.assertEquals(0, parts.size());
    }

    @isTest
    static void testIsValidNumber_Valid() {
        System.assertEquals(true, MassDeleteQueryHelper.isValidNumber('123.45'));
    }

    @isTest
    static void testIsValidNumber_Invalid() {
        System.assertEquals(false, MassDeleteQueryHelper.isValidNumber('abc'));
    }

    @isTest
    static void testIsValidDate_Valid() {
        System.assertEquals(true, MassDeleteQueryHelper.isValidDate('2024-01-01'));
    }

    @isTest
    static void testIsValidDate_Invalid() {
        System.assertEquals(false, MassDeleteQueryHelper.isValidDate('not-a-date'));
    }

    @isTest
    static void testIsValidDate_Blank() {
        System.assertEquals(false, MassDeleteQueryHelper.isValidDate(''));
    }

    @isTest
    static void testBuildWhereFromLogic() {
        List<String> parts = new List<String>{ 'Name = \'Test\'', 'Type = \'Direct\'' };
        String result = MassDeleteQueryHelper.buildWhereFromLogic(parts, '1 OR 2');
        System.assertEquals('Name = \'Test\' OR Type = \'Direct\'', result);
        
        System.assertEquals('', MassDeleteQueryHelper.buildWhereFromLogic(null, '1 OR 2'));
    }
}