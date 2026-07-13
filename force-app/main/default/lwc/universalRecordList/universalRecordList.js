import { LightningElement, api } from 'lwc';
import { PILL_COLORS } from 'c/urdThemes';

export default class UniversalRecordList extends LightningElement {
    @api records = [];
    @api fieldMetadata = [];
    @api pillFields = [];
    @api objectApiName = '';
    @api sortField = '';
    @api sortDirection = 'ASC';

    pillColorMap = {};

    get columns() {
        return this.fieldMetadata.filter(f => f.apiName !== 'Id');
    }

    get processedRecords() {
        return this.records.map(record => {
            const fields = this.columns.map(col => {
                const value = record[col.apiName];
                const isPill = this.pillFields.includes(col.apiName);
                const pillStyle = isPill && value
                    ? `background-color: ${this.getPillColor(String(value))}; color: #ffffff;`
                    : '';
                return {
                    key: col.apiName,
                    value: value != null ? String(value) : '',
                    isPill,
                    pillStyle,
                    label: col.label
                };
            });
            return {
                id: record.Id,
                fields
            };
        });
    }

    getPillColor(value) {
        if (!value) return PILL_COLORS[0];
        if (!this.pillColorMap[value]) {
            const idx = Object.keys(this.pillColorMap).length % PILL_COLORS.length;
            this.pillColorMap[value] = PILL_COLORS[idx];
        }
        return this.pillColorMap[value];
    }

    getSortIcon(fieldApiName) {
        if (fieldApiName !== this.sortField) return '';
        return this.sortDirection === 'ASC' ? 'utility:arrowup' : 'utility:arrowdown';
    }

    get columnsWithSort() {
        return this.columns.map(col => ({
            ...col,
            sortIcon: this.getSortIcon(col.apiName),
            isSorted: col.apiName === this.sortField,
            ariaSort: col.apiName === this.sortField
                ? (this.sortDirection === 'ASC' ? 'ascending' : 'descending')
                : 'none'
        }));
    }

    handleColumnSort(event) {
        const field = event.currentTarget.dataset.field;
        const direction = (field === this.sortField && this.sortDirection === 'ASC') ? 'DESC' : 'ASC';
        this.dispatchEvent(new CustomEvent('sortchange', {
            detail: { field, direction }
        }));
    }

    handleRowClick(event) {
        const recordId = event.currentTarget.dataset.id;
        this.dispatchEvent(new CustomEvent('recordclick', {
            detail: { recordId }
        }));
    }

    handleEdit(event) {
        event.stopPropagation();
        const recordId = event.currentTarget.dataset.id;
        this.dispatchEvent(new CustomEvent('recordedit', {
            detail: { recordId }
        }));
    }

    handleDelete(event) {
        event.stopPropagation();
        const recordId = event.currentTarget.dataset.id;
        this.dispatchEvent(new CustomEvent('recorddelete', {
            detail: { recordId }
        }));
    }
}
