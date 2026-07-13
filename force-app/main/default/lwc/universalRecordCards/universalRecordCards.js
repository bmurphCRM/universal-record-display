import { LightningElement, api } from 'lwc';
import { PILL_COLORS } from 'c/urdThemes';

export default class UniversalRecordCards extends LightningElement {
    @api records = [];
    @api fieldMetadata = [];
    @api pillFields = [];
    @api cardsPerRow = 5;
    @api objectApiName = '';

    pillColorMap = {};

    get gridStyle() {
        const cols = this.cardsPerRow || 5;
        return `grid-template-columns: repeat(${cols}, 1fr);`;
    }

    get processedRecords() {
        return this.records.map(record => {
            const titleField = this.fieldMetadata.length > 0 ? this.fieldMetadata[0] : null;
            const title = titleField ? (record[titleField.apiName] || 'Untitled') : 'Untitled';
            const fields = this.fieldMetadata
                .filter(f => f.apiName !== 'Id')
                .slice(1)
                .map(col => {
                    const value = record[col.apiName];
                    const isPill = this.pillFields.includes(col.apiName);
                    const pillStyle = isPill && value
                        ? `background-color: ${this.getPillColor(String(value))}; color: #ffffff;`
                        : '';
                    return {
                        key: col.apiName,
                        label: col.label,
                        value: value != null ? String(value) : '',
                        isPill,
                        pillStyle
                    };
                });
            return {
                id: record.Id,
                title: String(title),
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

    handleCardClick(event) {
        const recordId = event.currentTarget.dataset.id;
        this.dispatchEvent(new CustomEvent('recordclick', {
            detail: { recordId }
        }));
    }
}
