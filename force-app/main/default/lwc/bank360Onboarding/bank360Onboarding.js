import { LightningElement } from 'lwc';
import recent from '@salesforce/apex/Bank360Controller.recent';
import verify from '@salesforce/apex/Bank360Controller.verify';

export default class Bank360Onboarding extends LightningElement {
    rows = [];
    busy = false;
    error = '';
    result = '';

    get hasRows() {
        return this.rows.length > 0;
    }

    connectedCallback() {
        this.refresh();
    }

    async refresh() {
        if (this.busy) return;
        this.busy = true;
        this.error = '';
        this.result = '';
        try {
            this.rows = await recent();
        } catch (error) {
            this.rows = [];
            this.error = error?.body?.message || 'Unable to load onboarding records.';
        } finally {
            this.busy = false;
        }
    }

    async runVerification(event) {
        if (this.busy) return;
        this.busy = true;
        this.error = '';
        this.result = '';
        const externalId = event.currentTarget.dataset.reference;
        try {
            const decision = await verify({ externalId });
            this.result = `${externalId}: ${decision}`;
        } catch (error) {
            this.error = error?.body?.message || 'Unable to verify this record.';
        } finally {
            this.busy = false;
        }
    }
}
