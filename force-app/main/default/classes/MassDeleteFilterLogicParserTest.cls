@isTest
private class MassDeleteFilterLogicParserTest {

    @isTest
    static void testValidate_Valid() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND (2 OR 3)', 3);
        System.assertEquals(0, errors.size());
    }

    @isTest
    static void testValidate_Blank() {
        List<String> errors = MassDeleteFilterLogicParser.validate('', 3);
        System.assertEquals(0, errors.size());
    }

    @isTest
    static void testValidate_MissingCondition() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND 2', 3);
        System.assertEquals(1, errors.size());
        System.assert(errors[0].contains('Condition 3 is not referenced'));
    }

    @isTest
    static void testValidate_ConditionDoesNotExist() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND 4', 3);
        System.assertEquals(3, errors.size());
    }

    @isTest
    static void testValidate_UnexpectedToken() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND ABC', 2);
        System.assert(errors.size() > 0);
        System.assert(errors[0].contains('Unknown token'));
    }

    @isTest
    static void testValidate_UnbalancedParens1() {
        List<String> errors = MassDeleteFilterLogicParser.validate('(1 AND 2', 2);
        System.assert(errors.size() > 0);
        System.assert(errors[errors.size()-1].contains('Unbalanced parentheses'));
    }

    @isTest
    static void testValidate_UnbalancedParens2() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND 2)', 2);
        System.assert(errors.size() > 0);
        System.assert(errors[0].contains('Unexpected closing parenthesis'));
    }

    @isTest
    static void testValidate_ConsecutiveOperators() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND OR 2', 2);
        System.assert(errors.size() > 0);
        System.assert(errors[0].contains('Invalid syntax'));
    }

    @isTest
    static void testValidate_StartWithOperator() {
        List<String> errors = MassDeleteFilterLogicParser.validate('AND 1 AND 2', 2);
        System.assert(errors.size() > 0);
        System.assert(errors[0].contains('Filter logic cannot start with'));
    }
    
    @isTest
    static void testValidate_EndWithOperator() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND 2 AND', 2);
        System.assert(errors.size() > 0);
        System.assert(errors[errors.size()-1].contains('Filter logic cannot end with'));
    }

    @isTest
    static void testBuildWhereClause_Blank() {
        List<String> sqls = new List<String>{'A=1', 'B=2'};
        String result = MassDeleteFilterLogicParser.buildWhereClause('', sqls);
        System.assertEquals('A=1 AND B=2', result);
    }

    @isTest
    static void testBuildWhereClause_EmptySqls() {
        String result = MassDeleteFilterLogicParser.buildWhereClause('1 AND 2', new List<String>());
        System.assertEquals('', result);
    }

    @isTest
    static void testBuildWhereClause_Logic() {
        List<String> sqls = new List<String>{'A', 'B', 'C', 'D'};
        String result = MassDeleteFilterLogicParser.buildWhereClause('(1 OR 2) AND (3 OR 4)', sqls);
        System.assertEquals('(A OR B) AND (C OR D)', result);
    }

    @isTest
    static void testTokenize() {
        List<String> tokens = MassDeleteFilterLogicParser.tokenize('1 AND ( 2 OR 3)');
        System.assertEquals(7, tokens.size());
        System.assertEquals('1', tokens[0]);
        System.assertEquals('AND', tokens[1]);
        System.assertEquals('(', tokens[2]);
        System.assertEquals('2', tokens[3]);
        System.assertEquals('OR', tokens[4]);
        System.assertEquals('3', tokens[5]);
        System.assertEquals(')', tokens[6]);
    }

    @isTest
    static void testParseIntSafe() {
        System.assertEquals(123, MassDeleteFilterLogicParser.parseIntSafe('123'));
        System.assertEquals(null, MassDeleteFilterLogicParser.parseIntSafe('12A'));
        System.assertEquals(null, MassDeleteFilterLogicParser.parseIntSafe('A12'));
    }
    
    @isTest
    static void testValidate_UnexpectedOpenParen() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 ( AND 2 )', 2);
        System.assert(errors.size() > 0);
    }

    @isTest
    static void testValidate_UnexpectedCloseParen() {
        List<String> errors = MassDeleteFilterLogicParser.validate('( 1 AND ) 2', 2);
        System.assert(errors.size() > 0);
    }

    @isTest
    static void testValidate_MissingOperator() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 2', 2);
        System.assert(errors.size() > 0);
    }

    @isTest
    static void testValidate_MixedOperators() {
        List<String> errors = MassDeleteFilterLogicParser.validate('1 AND 2 OR 3', 3);
        System.assertEquals(1, errors.size(), 'Should have mixed operator error');
        System.assert(errors[0].contains('Mixed operators'), 'Error should mention mixed operators');

        List<String> validErrors = MassDeleteFilterLogicParser.validate('1 AND (2 OR 3)', 3);
        System.assertEquals(0, validErrors.size(), 'Valid parentheses should pass');
    }
}