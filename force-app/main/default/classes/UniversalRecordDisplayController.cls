/**
 * Controller for the Universal Record Display LWC.
 * Provides dynamic SOQL queries, field metadata, record creation, and deletion
 * for any SObject specified at design time.
 */
public with sharing class UniversalRecordDisplayController {

    /**
     * Retrieves records from any SObject with pagination, search, and sort.
     * @param objectApiName API name of the SObject to query
     * @param fields List of field API names to retrieve
     * @param sortField Field to sort by
     * @param sortDirection ASC or DESC
     * @param searchTerm Optional search term for LIKE filtering on Name field
     * @param recordLimit Number of records per page
     * @param offset Pagination offset
     * @return List of record maps containing field values
     */
    @AuraEnabled
    public static RecordResult getRecords(
        String objectApiName,
        List<String> fields,
        String sortField,
        String sortDirection,
        String searchTerm,
        List<String> searchFields,
        Integer recordLimit,
        Integer offset
    ) {
        validateObjectName(objectApiName);
        List<String> validFields = validateFields(objectApiName, fields);

        if (validFields.isEmpty()) {
            throw new AuraHandledException('No valid fields specified for the selected object.');
        }

        if (!validFields.contains('Id')) {
            validFields.add(0, 'Id');
        }

        String sortDir = (sortDirection == 'DESC') ? 'DESC' : 'ASC';
        String validSortField = String.isNotBlank(sortField) && validFields.contains(sortField)
            ? sortField
            : validFields[0];

        Integer queryLimit = (recordLimit != null && recordLimit > 0 && recordLimit <= 200)
            ? recordLimit
            : 10;
        Integer queryOffset = (offset != null && offset >= 0) ? offset : 0;

        String query = 'SELECT ' + String.join(validFields, ', ') +
            ' FROM ' + String.escapeSingleQuotes(objectApiName);

        if (String.isNotBlank(searchTerm)) {
            List<String> searchConditions = buildSearchConditions(objectApiName, searchFields);
            if (!searchConditions.isEmpty()) {
                String safeTerm = '%' + String.escapeSingleQuotes(searchTerm.trim()) + '%';
                query += ' WHERE (' + String.join(searchConditions, ' OR ') + ')';
            }
        }

        query += ' ORDER BY ' + String.escapeSingleQuotes(validSortField) + ' ' + sortDir;
        query += ' LIMIT :queryLimit OFFSET :queryOffset';

        List<SObject> records = Database.query(query, AccessLevel.USER_MODE);

        Integer totalCount = getTotalCount(objectApiName, searchTerm, searchFields);

        List<Map<String, Object>> recordMaps = new List<Map<String, Object>>();
        for (SObject rec : records) {
            Map<String, Object> recordMap = new Map<String, Object>();
            for (String field : validFields) {
                recordMap.put(field, rec.get(field));
            }
            recordMaps.add(recordMap);
        }

        RecordResult result = new RecordResult();
        result.records = recordMaps;
        result.totalCount = totalCount;
        return result;
    }

    /**
     * Returns field metadata for a given SObject, used for dynamic rendering.
     * @param objectApiName API name of the SObject
     * @return List of field descriptor objects
     */
    @AuraEnabled(cacheable=true)
    public static List<FieldDescriptor> getFieldMetadata(String objectApiName) {
        validateObjectName(objectApiName);
        Schema.DescribeSObjectResult objDescribe = Schema.getGlobalDescribe()
            .get(objectApiName)
            .getDescribe();
        Map<String, Schema.SObjectField> fieldMap = objDescribe.fields.getMap();

        List<FieldDescriptor> descriptors = new List<FieldDescriptor>();
        for (String fieldName : fieldMap.keySet()) {
            Schema.DescribeFieldResult fieldDescribe = fieldMap.get(fieldName).getDescribe();
            if (!fieldDescribe.isAccessible()) {
                continue;
            }
            FieldDescriptor fd = new FieldDescriptor();
            fd.apiName = fieldDescribe.getName();
            fd.label = fieldDescribe.getLabel();
            fd.type = fieldDescribe.getType().name();
            fd.isCreateable = fieldDescribe.isCreateable();
            fd.isUpdateable = fieldDescribe.isUpdateable();
            fd.isRequired = !fieldDescribe.isNillable() && fieldDescribe.isCreateable();
            fd.referenceTo = new List<String>();

            if (fieldDescribe.getType() == Schema.DisplayType.PICKLIST ||
                fieldDescribe.getType() == Schema.DisplayType.MULTIPICKLIST) {
                fd.picklistValues = new List<PicklistOption>();
                for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
                    if (entry.isActive()) {
                        PicklistOption opt = new PicklistOption();
                        opt.label = entry.getLabel();
                        opt.value = entry.getValue();
                        fd.picklistValues.add(opt);
                    }
                }
            }

            if (fieldDescribe.getType() == Schema.DisplayType.REFERENCE) {
                for (Schema.SObjectType ref : fieldDescribe.getReferenceTo()) {
                    fd.referenceTo.add(ref.getDescribe().getName());
                }
            }

            descriptors.add(fd);
        }
        return descriptors;
    }

    /**
     * Returns only createable fields for the create record form.
     * @param objectApiName API name of the SObject
     * @return List of createable field descriptors
     */
    @AuraEnabled(cacheable=true)
    public static List<FieldDescriptor> getCreateableFields(String objectApiName) {
        List<FieldDescriptor> allFields = getFieldMetadata(objectApiName);
        List<FieldDescriptor> createableFields = new List<FieldDescriptor>();
        for (FieldDescriptor fd : allFields) {
            if (fd.isCreateable) {
                createableFields.add(fd);
            }
        }
        return createableFields;
    }

    /**
     * Creates a new record for the specified object.
     * @param objectApiName API name of the SObject
     * @param fieldValues Map of field API names to values
     * @return ActionResult with success status and record Id
     */
    @AuraEnabled
    public static ActionResult createRecord(String objectApiName, Map<String, Object> fieldValues) {
        validateObjectName(objectApiName);

        Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectApiName);
        SObject newRecord = sObjectType.newSObject();

        Map<String, Schema.SObjectField> fieldMap = sObjectType.getDescribe().fields.getMap();

        for (String fieldName : fieldValues.keySet()) {
            String lowerField = fieldName.toLowerCase();
            if (!fieldMap.containsKey(lowerField)) {
                continue;
            }
            Schema.DescribeFieldResult fieldDesc = fieldMap.get(lowerField).getDescribe();
            if (!fieldDesc.isCreateable()) {
                continue;
            }
            Object value = fieldValues.get(fieldName);
            if (value != null) {
                newRecord.put(fieldDesc.getName(), convertFieldValue(fieldDesc, value));
            }
        }

        try {
            Database.SaveResult sr = Database.insert(newRecord, AccessLevel.USER_MODE);
            ActionResult result = new ActionResult();
            result.isSuccess = sr.isSuccess();
            result.recordId = sr.getId();
            if (!sr.isSuccess()) {
                result.errorMessage = sr.getErrors()[0].getMessage();
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Deletes a record by Id.
     * @param recordId Id of the record to delete
     * @return ActionResult with success status
     */
    @AuraEnabled
    public static ActionResult deleteRecord(Id recordId) {
        try {
            Database.DeleteResult dr = Database.delete(recordId, AccessLevel.USER_MODE);
            ActionResult result = new ActionResult();
            result.isSuccess = dr.isSuccess();
            result.recordId = recordId;
            if (!dr.isSuccess()) {
                result.errorMessage = dr.getErrors()[0].getMessage();
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    private static void validateObjectName(String objectApiName) {
        if (String.isBlank(objectApiName)) {
            throw new AuraHandledException('Object API name is required.');
        }
        if (!Schema.getGlobalDescribe().containsKey(objectApiName.toLowerCase())) {
            throw new AuraHandledException('Invalid object: ' + objectApiName);
        }
    }

    private static List<String> validateFields(String objectApiName, List<String> fields) {
        if (fields == null || fields.isEmpty()) {
            return new List<String>();
        }
        Map<String, Schema.SObjectField> fieldMap = Schema.getGlobalDescribe()
            .get(objectApiName.toLowerCase())
            .getDescribe()
            .fields.getMap();

        List<String> validFields = new List<String>();
        for (String field : fields) {
            String lowerField = field.trim().toLowerCase();
            if (fieldMap.containsKey(lowerField)) {
                Schema.DescribeFieldResult fdr = fieldMap.get(lowerField).getDescribe();
                if (fdr.isAccessible()) {
                    validFields.add(fdr.getName());
                }
            }
        }
        return validFields;
    }

    private static Integer getTotalCount(String objectApiName, String searchTerm, List<String> searchFields) {
        String countQuery = 'SELECT COUNT() FROM ' + String.escapeSingleQuotes(objectApiName);
        if (String.isNotBlank(searchTerm)) {
            List<String> searchConditions = buildSearchConditions(objectApiName, searchFields);
            if (!searchConditions.isEmpty()) {
                String safeTerm = '%' + String.escapeSingleQuotes(searchTerm.trim()) + '%';
                countQuery += ' WHERE (' + String.join(searchConditions, ' OR ') + ')';
            }
        }
        return Database.countQuery(countQuery, AccessLevel.USER_MODE);
    }

    private static List<String> buildSearchConditions(String objectApiName, List<String> searchFields) {
        Map<String, Schema.SObjectField> fieldMap = Schema.getGlobalDescribe()
            .get(objectApiName.toLowerCase())
            .getDescribe()
            .fields.getMap();

        List<String> fieldsToSearch = new List<String>();

        if (searchFields != null && !searchFields.isEmpty()) {
            fieldsToSearch.addAll(searchFields);
        } else if (fieldMap.containsKey('name')) {
            fieldsToSearch.add('Name');
        }

        List<String> conditions = new List<String>();
        Set<Schema.DisplayType> searchableTypes = new Set<Schema.DisplayType>{
            Schema.DisplayType.STRING,
            Schema.DisplayType.TEXTAREA,
            Schema.DisplayType.EMAIL,
            Schema.DisplayType.PHONE,
            Schema.DisplayType.URL,
            Schema.DisplayType.PICKLIST
        };

        for (String fieldName : fieldsToSearch) {
            String lowerField = fieldName.trim().toLowerCase();
            if (fieldMap.containsKey(lowerField)) {
                Schema.DescribeFieldResult fdr = fieldMap.get(lowerField).getDescribe();
                if (fdr.isAccessible() && searchableTypes.contains(fdr.getType())) {
                    conditions.add(fdr.getName() + ' LIKE :safeTerm');
                }
            }
        }
        return conditions;
    }

    private static Object convertFieldValue(Schema.DescribeFieldResult fieldDesc, Object value) {
        Schema.DisplayType fieldType = fieldDesc.getType();
        String stringVal = String.valueOf(value);

        if (fieldType == Schema.DisplayType.DATE) {
            return Date.valueOf(stringVal);
        } else if (fieldType == Schema.DisplayType.DATETIME) {
            return Datetime.valueOf(stringVal);
        } else if (fieldType == Schema.DisplayType.DOUBLE || fieldType == Schema.DisplayType.CURRENCY ||
                   fieldType == Schema.DisplayType.PERCENT) {
            return Decimal.valueOf(stringVal);
        } else if (fieldType == Schema.DisplayType.INTEGER) {
            return Integer.valueOf(stringVal);
        } else if (fieldType == Schema.DisplayType.BOOLEAN) {
            return Boolean.valueOf(stringVal);
        }
        return stringVal;
    }

    public class RecordResult {
        @AuraEnabled public List<Map<String, Object>> records;
        @AuraEnabled public Integer totalCount;
    }

    public class ActionResult {
        @AuraEnabled public Boolean isSuccess;
        @AuraEnabled public Id recordId;
        @AuraEnabled public String errorMessage;
    }

    public class FieldDescriptor {
        @AuraEnabled public String apiName;
        @AuraEnabled public String label;
        @AuraEnabled public String type;
        @AuraEnabled public Boolean isCreateable;
        @AuraEnabled public Boolean isUpdateable;
        @AuraEnabled public Boolean isRequired;
        @AuraEnabled public List<PicklistOption> picklistValues;
        @AuraEnabled public List<String> referenceTo;
    }

    public class PicklistOption {
        @AuraEnabled public String label;
        @AuraEnabled public String value;
    }
}
