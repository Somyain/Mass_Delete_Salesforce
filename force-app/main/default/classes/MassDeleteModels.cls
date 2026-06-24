public class MassDeleteModels {

    public class ObjectInfo {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
    }

    public class FieldInfo {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String dataType;
        @AuraEnabled public Boolean isPicklist;
        @AuraEnabled public List<PicklistValueInfo> picklistValues;
    }

    public class PicklistValueInfo {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
    }

    public class FilterCondition {
        @AuraEnabled public String fieldName { get; set; }
        @AuraEnabled public String operator  { get; set; }
        @AuraEnabled public String value     { get; set; }
    }

    public class SearchResult {
        @AuraEnabled public List<String> columns;
        @AuraEnabled public List<RecordRow> records;
    }

    public class RecordRow {
        @AuraEnabled public Id recordId;
        @AuraEnabled public Map<String, Object> values;
    }
}