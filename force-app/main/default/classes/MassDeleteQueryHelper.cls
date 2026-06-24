public class MassDeleteQueryHelper {

    private static Set<String> ALLOWED_OPERATORS = new Set<String>{ '=', '!=', '>', '<', '>=', '<=', 'LIKE' };

    @TestVisible
    public static List<String> buildWhereParts(
        List<MassDeleteModels.FilterCondition> filters,
        Map<String, Schema.SObjectField> fieldMap
    ) {
        List<String> whereParts = new List<String>();
        if (filters == null) return whereParts;

        for (MassDeleteModels.FilterCondition filter : filters) {
            if (String.isBlank(filter.fieldName) || String.isBlank(filter.operator)) continue;
            String fieldKey = filter.fieldName.toLowerCase();
            if (!fieldMap.containsKey(fieldKey)) continue;
            if (filter.operator == 'IS_NULL') {
                whereParts.add(filter.fieldName + ' = null');
                continue;
            }
            if (filter.operator == 'IS_NOT_NULL') {
                whereParts.add(filter.fieldName + ' != null');
                continue;
            }
            if (String.isBlank(filter.value)) continue;
            String rawOperator = filter.operator;
            if (rawOperator == '=true' || rawOperator == '=false') {
            } else if (!ALLOWED_OPERATORS.contains(rawOperator)) {
                continue;
            }

            Schema.DescribeFieldResult fd = fieldMap.get(fieldKey).getDescribe();
            Schema.DisplayType fieldType = fd.getType();
            String value = filter.value;

            if (fieldType == Schema.DisplayType.BOOLEAN) {
                Boolean boolVal = (filter.operator == '=true');
                whereParts.add(filter.fieldName + ' = ' + boolVal);
                continue;
            }

            if (fieldType == Schema.DisplayType.DOUBLE
                || fieldType == Schema.DisplayType.INTEGER
                || fieldType == Schema.DisplayType.LONG
                || fieldType == Schema.DisplayType.CURRENCY
                || fieldType == Schema.DisplayType.PERCENT) {
                if (!isValidNumber(value)) continue;
                whereParts.add(filter.fieldName + ' ' + rawOperator + ' ' + value);
                continue;
            }

            if (fieldType == Schema.DisplayType.DATE) {
                if (!isValidDate(value)) continue;
                whereParts.add(filter.fieldName + ' ' + rawOperator + ' ' + value);
                continue;
            }

            if (fieldType == Schema.DisplayType.DATETIME) {
                try {
                     String dtStr = value.replace('T', ' ');
                     if (dtStr.length() == 10) dtStr += ' 00:00:00';
                     else if (dtStr.length() == 16) dtStr += ':00';
                     
                     Datetime dt = Datetime.valueOf(dtStr);
                     String soqlDate = dt.formatGMT('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
                     whereParts.add(filter.fieldName + ' ' + rawOperator + ' ' + soqlDate);
                } catch (Exception e) {
                    // Skip invalid datetime values
                }
                continue;
            }

            if (fieldType == Schema.DisplayType.PICKLIST
                || fieldType == Schema.DisplayType.MULTIPICKLIST) {
                if (rawOperator != '=' && rawOperator != '!=') continue;
                whereParts.add(
                    filter.fieldName + ' ' + rawOperator + ' \''
                    + String.escapeSingleQuotes(value) + '\''
                );
                continue;
            }

            if (fieldType == Schema.DisplayType.ID
                || fieldType == Schema.DisplayType.REFERENCE) {
                if (rawOperator != '=' && rawOperator != '!=') continue;
                whereParts.add(
                    filter.fieldName + ' ' + rawOperator + ' \''
                    + String.escapeSingleQuotes(value) + '\''
                );
                continue;
            }

            if (rawOperator == 'LIKE') {
                whereParts.add(
                    filter.fieldName + ' LIKE \'%'
                    + String.escapeSingleQuotes(value) + '%\''
                );
            } else {
                whereParts.add(
                    filter.fieldName + ' ' + rawOperator + ' \''
                    + String.escapeSingleQuotes(value) + '\''
                );
            }
        }
        return whereParts;
    }

    public static Boolean isValidNumber(String value) {
        try { Decimal.valueOf(value); return true; }
        catch (Exception e) { return false; }
    }

    public static Boolean isValidDate(String value) {
        if (String.isBlank(value)) return false;
        try { Date.valueOf(value); return true; }
        catch (Exception e) { return false; }
    }

    public static String buildWhereFromLogic(List<String> whereParts, String filterLogic) {
        if (whereParts == null || whereParts.isEmpty()) return '';
        return MassDeleteFilterLogicParser.buildWhereClause(filterLogic, whereParts);
    }
}