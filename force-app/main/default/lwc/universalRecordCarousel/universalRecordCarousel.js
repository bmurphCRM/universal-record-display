import { LightningElement, api, track } from 'lwc';
import { PILL_COLORS } from 'c/urdThemes';

export default class UniversalRecordCarousel extends LightningElement {
    @api records = [];
    @api fieldMetadata = [];
    @api pillFields = [];
    @api objectApiName = '';

    @track currentIndex = 0;

    pillColorMap = {};

    get totalRecords() {
        return this.records.length;
    }

    get hasPrevious() {
        return this.currentIndex > 0;
    }

    get hasNext() {
        return this.currentIndex < this.totalRecords - 1;
    }

    get hasPreviousDisabled() {
        return !this.hasPrevious;
    }

    get hasNextDisabled() {
        return !this.hasNext;
    }

    get currentRecord() {
        if (this.totalRecords === 0) return null;
        const record = this.records[this.currentIndex];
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
    }

    get positionText() {
        return `${this.currentIndex + 1} of ${this.totalRecords}`;
    }

    get dots() {
        const dotsArray = [];
        const total = Math.min(this.totalRecords, 20);
        for (let i = 0; i < total; i++) {
            dotsArray.push({
                index: i,
                className: i === this.currentIndex ? 'dot active' : 'dot'
            });
        }
        return dotsArray;
    }

    get slideStyle() {
        return `transform: translateX(0);`;
    }

    getPillColor(value) {
        if (!value) return PILL_COLORS[0];
        if (!this.pillColorMap[value]) {
            const idx = Object.keys(this.pillColorMap).length % PILL_COLORS.length;
            this.pillColorMap[value] = PILL_COLORS[idx];
        }
        return this.pillColorMap[value];
    }

    handlePrevious() {
        if (this.hasPrevious) {
            this.currentIndex--;
        }
    }

    handleNext() {
        if (this.hasNext) {
            this.currentIndex++;
        }
    }

    handleDotClick(event) {
        const index = parseInt(event.currentTarget.dataset.index, 10);
        if (!isNaN(index)) {
            this.currentIndex = index;
        }
    }

    handleRecordClick() {
        if (this.currentRecord) {
            this.dispatchEvent(new CustomEvent('recordclick', {
                detail: { recordId: this.currentRecord.id }
            }));
        }
    }
}
