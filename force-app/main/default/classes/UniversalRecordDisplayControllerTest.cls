@isTest
private class UniversalRecordDisplayControllerTest {

    @TestSetup
    static void setupTestData() {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < 251; i++) {
            accounts.add(new Account(
                Name = 'Test Account ' + String.valueOf(i).leftPad(3, '0'),
                Industry = Math.mod(i, 2) == 0 ? 'Technology' : 'Finance',
                Type = Math.mod(i, 3) == 0 ? 'Customer' : 'Partner',
                Phone = '555-' + String.valueOf(1000 + i)
            ));
        }
        insert accounts;
    }

    @isTest
    static void shouldReturnRecords_WhenValidObjectAndFields() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Industry', 'Type' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', null, null, 10, 0
            );
        Test.stopTest();

        // Then
        Assert.areEqual(10, result.records.size(), 'Should return 10 records per page');
        Assert.areEqual(251, result.totalCount, 'Total count should be 251');
        Assert.isTrue(result.records[0].containsKey('Id'), 'Records should include Id field');
        Assert.isTrue(result.records[0].containsKey('Name'), 'Records should include Name field');
    }

    @isTest
    static void shouldReturnRecords_WhenSearchTermProvided() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Industry' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', 'Test Account 00', null, 200, 0
            );
        Test.stopTest();

        // Then
        Assert.isTrue(result.records.size() > 0, 'Should return records matching search term');
        Assert.isTrue(result.totalCount > 0, 'Total count should reflect search filter');
    }

    @isTest
    static void shouldReturnRecords_WhenDescSortDirection() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Industry' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'DESC', null, null, 10, 0
            );
        Test.stopTest();

        // Then
        Assert.areEqual(10, result.records.size(), 'Should return 10 records');
        String firstName = (String) result.records[0].get('Name');
        String secondName = (String) result.records[1].get('Name');
        Assert.isTrue(firstName.compareTo(secondName) >= 0,
            'Records should be sorted in descending order');
    }

    @isTest
    static void shouldHandlePagination_WhenOffsetProvided() {
        // Given
        List<String> fields = new List<String>{ 'Name' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult firstPage =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', null, null, 10, 0
            );
        UniversalRecordDisplayController.RecordResult secondPage =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', null, null, 10, 10
            );
        Test.stopTest();

        // Then
        Assert.areEqual(10, firstPage.records.size(), 'First page should have 10 records');
        Assert.areEqual(10, secondPage.records.size(), 'Second page should have 10 records');
        Assert.areNotEqual(
            firstPage.records[0].get('Name'),
            secondPage.records[0].get('Name'),
            'Pages should return different records'
        );
    }

    @isTest
    static void shouldThrowException_WhenInvalidObjectName() {
        // Given
        List<String> fields = new List<String>{ 'Name' };

        // When/Then
        Test.startTest();
        try {
            UniversalRecordDisplayController.getRecords(
                'InvalidObject__c', fields, 'Name', 'ASC', null, null, 10, 0
            );
            Assert.fail('Expected AuraHandledException for invalid object');
        } catch (AuraHandledException e) {
            Assert.isTrue(e.getMessage().contains('Invalid object'),
                'Exception should indicate invalid object name');
        }
        Test.stopTest();
    }

    @isTest
    static void shouldThrowException_WhenBlankObjectName() {
        // Given
        List<String> fields = new List<String>{ 'Name' };

        // When/Then
        Test.startTest();
        try {
            UniversalRecordDisplayController.getRecords(
                '', fields, 'Name', 'ASC', null, null, 10, 0
            );
            Assert.fail('Expected AuraHandledException for blank object name');
        } catch (AuraHandledException e) {
            Assert.isTrue(e.getMessage().contains('required'),
                'Exception should indicate object name is required');
        }
        Test.stopTest();
    }

    @isTest
    static void shouldReturnEmptyList_WhenNoValidFields() {
        // Given
        List<String> fields = new List<String>{ 'FakeField__c', 'BogusField__c' };

        // When/Then
        Test.startTest();
        try {
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', null, null, 10, 0
            );
            Assert.fail('Expected AuraHandledException for no valid fields');
        } catch (AuraHandledException e) {
            Assert.isTrue(e.getMessage().contains('No valid fields'),
                'Exception should indicate no valid fields');
        }
        Test.stopTest();
    }

    @isTest
    static void shouldReturnFieldMetadata_WhenValidObject() {
        // When
        Test.startTest();
        List<UniversalRecordDisplayController.FieldDescriptor> descriptors =
            UniversalRecordDisplayController.getFieldMetadata('Account');
        Test.stopTest();

        // Then
        Assert.isTrue(descriptors.size() > 0, 'Should return field metadata for Account');
        Boolean foundName = false;
        for (UniversalRecordDisplayController.FieldDescriptor fd : descriptors) {
            Assert.isNotNull(fd.apiName, 'Field API name should not be null');
            Assert.isNotNull(fd.label, 'Field label should not be null');
            Assert.isNotNull(fd.type, 'Field type should not be null');
            if (fd.apiName == 'Name') {
                foundName = true;
            }
        }
        Assert.isTrue(foundName, 'Should include the Name field');
    }

    @isTest
    static void shouldReturnPicklistValues_WhenPicklistField() {
        // When
        Test.startTest();
        List<UniversalRecordDisplayController.FieldDescriptor> descriptors =
            UniversalRecordDisplayController.getFieldMetadata('Account');
        Test.stopTest();

        // Then
        UniversalRecordDisplayController.FieldDescriptor industryField = null;
        for (UniversalRecordDisplayController.FieldDescriptor fd : descriptors) {
            if (fd.apiName == 'Industry') {
                industryField = fd;
                break;
            }
        }
        Assert.isNotNull(industryField, 'Should find Industry field');
        Assert.areEqual('PICKLIST', industryField.type, 'Industry should be a picklist');
        Assert.isTrue(industryField.picklistValues.size() > 0,
            'Should return picklist values for Industry');
        Assert.isNotNull(industryField.picklistValues[0].label, 'Picklist option should have label');
        Assert.isNotNull(industryField.picklistValues[0].value, 'Picklist option should have value');
    }

    @isTest
    static void shouldReturnOnlyCreateableFields_WhenCalled() {
        // When
        Test.startTest();
        List<UniversalRecordDisplayController.FieldDescriptor> createableFields =
            UniversalRecordDisplayController.getCreateableFields('Account');
        Test.stopTest();

        // Then
        Assert.isTrue(createableFields.size() > 0, 'Should return createable fields');
        for (UniversalRecordDisplayController.FieldDescriptor fd : createableFields) {
            Assert.isTrue(fd.isCreateable, 'All returned fields should be createable');
        }
    }

    @isTest
    static void shouldCreateRecord_WhenValidFieldValues() {
        // Given
        Map<String, Object> fieldValues = new Map<String, Object>{
            'Name' => 'New Test Account',
            'Industry' => 'Technology',
            'Phone' => '555-9999'
        };

        // When
        Test.startTest();
        UniversalRecordDisplayController.ActionResult result =
            UniversalRecordDisplayController.createRecord('Account', fieldValues);
        Test.stopTest();

        // Then
        Assert.isTrue(result.isSuccess, 'Record creation should succeed');
        Assert.isNotNull(result.recordId, 'Should return new record Id');

        Account created = [SELECT Name, Industry, Phone FROM Account WHERE Id = :result.recordId];
        Assert.areEqual('New Test Account', created.Name, 'Name should match');
        Assert.areEqual('Technology', created.Industry, 'Industry should match');
        Assert.areEqual('555-9999', created.Phone, 'Phone should match');
    }

    @isTest
    static void shouldSkipNonCreateableFields_WhenCreatingRecord() {
        // Given — Id is not createable
        Map<String, Object> fieldValues = new Map<String, Object>{
            'Name' => 'Skip Field Account',
            'Id' => '001000000000000AAA'
        };

        // When
        Test.startTest();
        UniversalRecordDisplayController.ActionResult result =
            UniversalRecordDisplayController.createRecord('Account', fieldValues);
        Test.stopTest();

        // Then
        Assert.isTrue(result.isSuccess, 'Should succeed by skipping non-createable fields');
        Assert.isNotNull(result.recordId, 'Should return new record Id');
    }

    @isTest
    static void shouldSkipInvalidFields_WhenCreatingRecord() {
        // Given
        Map<String, Object> fieldValues = new Map<String, Object>{
            'Name' => 'Invalid Field Account',
            'TotallyFakeField__c' => 'some value'
        };

        // When
        Test.startTest();
        UniversalRecordDisplayController.ActionResult result =
            UniversalRecordDisplayController.createRecord('Account', fieldValues);
        Test.stopTest();

        // Then
        Assert.isTrue(result.isSuccess, 'Should succeed by skipping invalid field names');
    }

    @isTest
    static void shouldDeleteRecord_WhenValidId() {
        // Given
        Account acc = [SELECT Id FROM Account LIMIT 1];

        // When
        Test.startTest();
        UniversalRecordDisplayController.ActionResult result =
            UniversalRecordDisplayController.deleteRecord(acc.Id);
        Test.stopTest();

        // Then
        Assert.isTrue(result.isSuccess, 'Delete should succeed');
        Assert.areEqual(acc.Id, result.recordId, 'Should return the deleted record Id');
        List<Account> remaining = [SELECT Id FROM Account WHERE Id = :acc.Id];
        Assert.areEqual(0, remaining.size(), 'Record should be deleted');
    }

    @isTest
    static void shouldThrowException_WhenDeletingInvalidId() {
        // Given — fabricated Id that doesn't exist
        Id fakeId = Account.SObjectType.getDescribe().getKeyPrefix() + '000000000099';

        // When/Then
        Test.startTest();
        try {
            UniversalRecordDisplayController.deleteRecord(fakeId);
            Assert.fail('Expected AuraHandledException for invalid record Id');
        } catch (AuraHandledException e) {
            Assert.isNotNull(e.getMessage(), 'Should have an error message');
        }
        Test.stopTest();
    }

    @isTest
    static void shouldHandleLargeLimit_WhenExceedsMax() {
        // Given — limit of 300 should be capped to default 10
        List<String> fields = new List<String>{ 'Name' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', null, null, 300, 0
            );
        Test.stopTest();

        // Then — limit exceeds 200, so defaults to 10
        Assert.areEqual(10, result.records.size(),
            'Should cap to default 10 when limit exceeds 200');
    }

    @isTest
    static void shouldDefaultSort_WhenInvalidSortFieldProvided() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Industry' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'NonExistentField__c', 'ASC', null, null, 10, 0
            );
        Test.stopTest();

        // Then — should use first valid field (Id) as sort
        Assert.areEqual(10, result.records.size(), 'Should still return results');
    }

    @isTest
    static void shouldReturnFieldMetadata_WhenInvalidObjectThrows() {
        // When/Then
        Test.startTest();
        try {
            UniversalRecordDisplayController.getFieldMetadata('CompletelyFakeObject__c');
            Assert.fail('Expected AuraHandledException for invalid object');
        } catch (AuraHandledException e) {
            Assert.isTrue(e.getMessage().contains('Invalid object'),
                'Exception should indicate invalid object');
        }
        Test.stopTest();
    }

    @isTest
    static void shouldSearchMultipleFields_WhenSearchFieldsProvided() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Phone' };
        List<String> searchFields = new List<String>{ 'Name', 'Phone' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', '555-1001', searchFields, 200, 0
            );
        Test.stopTest();

        // Then
        Assert.isTrue(result.records.size() > 0, 'Should find records matching Phone search');
        Assert.isTrue(result.totalCount > 0, 'Total count should reflect multi-field search');
    }

    @isTest
    static void shouldDefaultToName_WhenSearchFieldsEmpty() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Industry' };
        List<String> searchFields = new List<String>();

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', 'Test Account 001', searchFields, 200, 0
            );
        Test.stopTest();

        // Then
        Assert.isTrue(result.records.size() > 0, 'Should fall back to Name search when searchFields is empty');
    }

    @isTest
    static void shouldIgnoreInvalidSearchFields() {
        // Given
        List<String> fields = new List<String>{ 'Name' };
        List<String> searchFields = new List<String>{ 'Name', 'TotallyFakeField__c' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', 'Test Account 001', searchFields, 200, 0
            );
        Test.stopTest();

        // Then
        Assert.isTrue(result.records.size() > 0, 'Should ignore invalid fields and still search valid ones');
    }

    @isTest
    static void shouldSearchPicklistField_WhenInSearchFields() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Industry' };
        List<String> searchFields = new List<String>{ 'Industry' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', 'Technology', searchFields, 200, 0
            );
        Test.stopTest();

        // Then
        Assert.isTrue(result.records.size() > 0, 'Should find records by picklist value');
        for (Map<String, Object> rec : result.records) {
            Assert.areEqual('Technology', rec.get('Industry'),
                'All results should match the searched Industry');
        }
    }

    @isTest
    static void shouldBulkProcessRecords_When251Records() {
        // Given
        List<String> fields = new List<String>{ 'Name', 'Industry', 'Type', 'Phone' };

        // When
        Test.startTest();
        UniversalRecordDisplayController.RecordResult result =
            UniversalRecordDisplayController.getRecords(
                'Account', fields, 'Name', 'ASC', null, null, 200, 0
            );
        Test.stopTest();

        // Then
        Assert.areEqual(200, result.records.size(), 'Should return max 200 records in one page');
        Assert.areEqual(251, result.totalCount, 'Total count should reflect all 251 records');
        for (Map<String, Object> rec : result.records) {
            Assert.isNotNull(rec.get('Name'), 'Name should not be null');
        }
    }
}
