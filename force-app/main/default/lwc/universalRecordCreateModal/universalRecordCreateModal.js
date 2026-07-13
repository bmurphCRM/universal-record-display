import { LightningElement, api, track } from 'lwc';
import getCreateableFields from '@salesforce/apex/UniversalRecordDisplayController.getCreateableFields';
import createRecord from '@salesforce/apex/UniversalRecordDisplayController.createRecord';

export default class UniversalRecordCreateModal extends LightningElement {
    @api objectApiName = '';
    @api fields = '';

    @track createableFields = [];
    @track fieldValues = {};
    @track isLoading = false;
    @track error = '';

    connectedCallback() {
        this.loadCreateableFields();
    }

    get fieldList() {
        if (!this.fields) return [];
        return this.fields.split(',').map(f => f.trim()).filter(f => f);
    }

    get formFields() {
        return this.createableFields
            .filter(f => this.fieldList.includes(f.apiName))
            .map(f => ({
                ...f,
                isText: this.isTextType(f.type),
                isNumber: f.type === 'DOUBLE' || f.type === 'INTEGER' || f.type === 'CURRENCY' || f.type === 'PERCENT',
                isDate: f.type === 'DATE',
                isDateTime: f.type === 'DATETIME',
                isCheckbox: f.type === 'BOOLEAN',
                isPicklist: f.type === 'PICKLIST',
                isTextarea: f.type === 'TEXTAREA',
                isEmail: f.type === 'EMAIL',
                isPhone: f.type === 'PHONE',
                isUrl: f.type === 'URL',
                picklistOptions: f.picklistValues || [],
                value: this.fieldValues[f.apiName] || ''
            }));
    }

    get hasFields() {
        return this.formFields.length > 0;
    }

    isTextType(type) {
        const textTypes = ['STRING', 'ID', 'REFERENCE', 'ENCRYPTEDSTRING'];
        return textTypes.includes(type);
    }

    loadCreateableFields() {
        this.isLoading = true;
        getCreateableFields({ objectApiName: this.objectApiName })
            .then(result => {
                this.createableFields = result;
            })
            .catch(err => {
                this.error = err?.body?.message || 'Failed to load field metadata.';
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleFieldChange(event) {
        const fieldName = event.target.dataset.field;
        let value;
        if (event.target.type === 'checkbox' || event.target.type === 'toggle') {
            value = event.target.checked;
        } else {
            value = event.target.value;
        }
        this.fieldValues = { ...this.fieldValues, [fieldName]: value };
    }

    handleSave() {
        const inputs = this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-textarea');
        let isValid = true;
        inputs.forEach(input => {
            if (!input.reportValidity()) {
                isValid = false;
            }
        });

        if (!isValid) return;

        this.isLoading = true;
        this.error = '';

        createRecord({
            objectApiName: this.objectApiName,
            fieldValues: this.fieldValues
        })
            .then(result => {
                if (result.isSuccess) {
                    this.dispatchEvent(new CustomEvent('createsuccess', {
                        detail: { recordId: result.recordId }
                    }));
                } else {
                    this.error = result.errorMessage || 'Failed to create record.';
                }
            })
            .catch(err => {
                this.error = err?.body?.message || 'An error occurred while creating the record.';
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('closemodal'));
    }
}
