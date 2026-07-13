import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRecords from '@salesforce/apex/UniversalRecordDisplayController.getRecords';
import getFieldMetadata from '@salesforce/apex/UniversalRecordDisplayController.getFieldMetadata';
import deleteRecord from '@salesforce/apex/UniversalRecordDisplayController.deleteRecord';
import { THEMES, PILL_COLORS } from 'c/urdThemes';

export default class UniversalRecordDisplay extends NavigationMixin(LightningElement) {
    @api objectApiName = '';
    @api fields = '';
    @api defaultViewMode = 'Card';
    @api recordsPerPage = 10;
    @api sortField = '';
    @api sortDirection = 'ASC';
    @api theme = 'Ocean Blue';
    @api primaryColorOverride = '';
    @api secondaryColorOverride = '';
    @api accentColorOverride = '';
    @api textColorOverride = '';
    @api backgroundColorOverride = '';
    @api pillFields = '';
    @api showSearch = false;
    @api searchFields = '';
    @api cardsPerRow = 5;
    @api allowCreate = false;
    @api otherComments = '';

    @track records = [];
    @track fieldMetadata = [];
    @track totalCount = 0;
    @track isLoading = false;
    @track errorMessage = '';
    @track currentViewMode = '';
    @track currentSortField = '';
    @track currentSortDirection = 'ASC';
    @track searchTerm = '';
    @track offset = 0;
    @track showCreateModal = false;
    @track showDeleteConfirm = false;
    @track recordToDelete = null;

    delayTimeout;
    pillFieldSet = new Set();
    pillColorMap = {};

    connectedCallback() {
        this.currentViewMode = this.defaultViewMode || 'Card';
        this.currentSortField = this.sortField;
        this.currentSortDirection = this.sortDirection || 'ASC';
        this.buildPillFieldSet();
        this.loadFieldMetadata();
        this.loadRecords();
    }

    buildPillFieldSet() {
        if (this.pillFields) {
            this.pillFields.split(',').forEach(f => {
                this.pillFieldSet.add(f.trim());
            });
        }
    }

    get fieldList() {
        if (!this.fields) return [];
        return this.fields.split(',').map(f => f.trim()).filter(f => f);
    }

    get searchFieldList() {
        if (!this.searchFields) return [];
        return this.searchFields.split(',').map(f => f.trim()).filter(f => f);
    }

    get isListView() {
        return this.currentViewMode === 'List';
    }

    get isCardView() {
        return this.currentViewMode === 'Card';
    }

    get isCarouselView() {
        return this.currentViewMode === 'Carousel';
    }

    get hasRecords() {
        return this.records.length > 0;
    }

    get hasMoreRecords() {
        return this.records.length < this.totalCount;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasRecords && !this.errorMessage;
    }

    get sortDirectionIcon() {
        return this.currentSortDirection === 'ASC' ? 'utility:arrowup' : 'utility:arrowdown';
    }

    get computedThemeStyle() {
        const themeValues = THEMES[this.theme] || THEMES['Ocean Blue'];
        const primary = this.primaryColorOverride || themeValues.primary;
        const secondary = this.secondaryColorOverride || themeValues.secondary;
        const accent = this.accentColorOverride || themeValues.accent;
        const text = this.textColorOverride || themeValues.text;
        const background = this.backgroundColorOverride || themeValues.background;

        return `--urd-primary:${primary};--urd-secondary:${secondary};--urd-accent:${accent};--urd-text:${text};--urd-background:${background};`;
    }

    get sortOptions() {
        return this.fieldMetadata
            .filter(f => this.fieldList.includes(f.apiName))
            .map(f => ({ label: f.label, value: f.apiName }));
    }

    get listViewClass() {
        return this.currentViewMode === 'List' ? 'view-btn active' : 'view-btn';
    }

    get cardViewClass() {
        return this.currentViewMode === 'Card' ? 'view-btn active' : 'view-btn';
    }

    get carouselViewClass() {
        return this.currentViewMode === 'Carousel' ? 'view-btn active' : 'view-btn';
    }

    get pillFieldsList() {
        return Array.from(this.pillFieldSet);
    }

    get displayFields() {
        return this.fieldMetadata.filter(f => this.fieldList.includes(f.apiName));
    }

    getPillColor(value) {
        if (!value) return PILL_COLORS[0];
        if (!this.pillColorMap[value]) {
            const idx = Object.keys(this.pillColorMap).length % PILL_COLORS.length;
            this.pillColorMap[value] = PILL_COLORS[idx];
        }
        return this.pillColorMap[value];
    }

    loadFieldMetadata() {
        if (!this.objectApiName) return;
        getFieldMetadata({ objectApiName: this.objectApiName })
            .then(result => {
                this.fieldMetadata = result;
            })
            .catch(error => {
                this.handleError(error);
            });
    }

    loadRecords() {
        if (!this.objectApiName || this.fieldList.length === 0) return;
        this.isLoading = true;
        this.errorMessage = '';

        getRecords({
            objectApiName: this.objectApiName,
            fields: this.fieldList,
            sortField: this.currentSortField,
            sortDirection: this.currentSortDirection,
            searchTerm: this.searchTerm,
            searchFields: this.searchFieldList,
            recordLimit: this.recordsPerPage,
            offset: this.offset
        })
            .then(result => {
                if (this.offset === 0) {
                    this.records = result.records;
                } else {
                    this.records = [...this.records, ...result.records];
                }
                this.totalCount = result.totalCount;
            })
            .catch(error => {
                this.handleError(error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleSearchChange(event) {
        const value = event.target.value;
        clearTimeout(this.delayTimeout);
        this.delayTimeout = setTimeout(() => {
            this.searchTerm = value;
            this.offset = 0;
            this.loadRecords();
        }, 300);
    }

    handleSortChange(event) {
        this.currentSortField = event.detail.value;
        this.offset = 0;
        this.loadRecords();
    }

    handleSortDirectionToggle() {
        this.currentSortDirection = this.currentSortDirection === 'ASC' ? 'DESC' : 'ASC';
        this.offset = 0;
        this.loadRecords();
    }

    handleLoadMore() {
        this.offset = this.records.length;
        this.loadRecords();
    }

    handleViewChange(event) {
        this.currentViewMode = event.currentTarget.dataset.view;
    }

    handleRecordClick(event) {
        const recordId = event.detail.recordId;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: this.objectApiName,
                actionName: 'view'
            }
        });
    }

    handleRecordEdit(event) {
        const recordId = event.detail.recordId;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: this.objectApiName,
                actionName: 'edit'
            }
        });
    }

    handleRecordDelete(event) {
        this.recordToDelete = event.detail.recordId;
        this.showDeleteConfirm = true;
    }

    handleConfirmDelete() {
        if (!this.recordToDelete) return;
        this.isLoading = true;
        deleteRecord({ recordId: this.recordToDelete })
            .then(result => {
                if (result.isSuccess) {
                    this.showToast('Success', 'Record deleted successfully.', 'success');
                    this.offset = 0;
                    this.loadRecords();
                } else {
                    this.showToast('Error', result.errorMessage, 'error');
                }
            })
            .catch(error => {
                this.handleError(error);
            })
            .finally(() => {
                this.isLoading = false;
                this.showDeleteConfirm = false;
                this.recordToDelete = null;
            });
    }

    handleCancelDelete() {
        this.showDeleteConfirm = false;
        this.recordToDelete = null;
    }

    handleOpenCreate() {
        this.showCreateModal = true;
    }

    handleCreateSuccess() {
        this.showCreateModal = false;
        this.showToast('Success', 'Record created successfully.', 'success');
        this.offset = 0;
        this.loadRecords();
    }

    handleCreateCancel() {
        this.showCreateModal = false;
    }

    handleSort(event) {
        this.currentSortField = event.detail.field;
        this.currentSortDirection = event.detail.direction;
        this.offset = 0;
        this.loadRecords();
    }

    handleError(error) {
        const message = error?.body?.message || error?.message || 'An unexpected error occurred.';
        this.errorMessage = message;
        this.showToast('Error', message, 'error');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
