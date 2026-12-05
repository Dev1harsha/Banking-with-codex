import { createElement } from 'lwc';
import Bank360Onboarding from 'c/bank360Onboarding';
import recent from '@salesforce/apex/Bank360Controller.recent';
import verify from '@salesforce/apex/Bank360Controller.verify';

jest.mock('@salesforce/apex/Bank360Controller.recent', () => ({ default: jest.fn() }), { virtual: true });
jest.mock('@salesforce/apex/Bank360Controller.verify', () => ({ default: jest.fn() }), { virtual: true });

const settle = async () => {
    await Promise.resolve();
    await Promise.resolve();
};

function mount() {
    const element = createElement('c-bank360-onboarding', { is: Bank360Onboarding });
    document.body.appendChild(element);
    return element.shadowRoot;
}

afterEach(() => {
    while (document.body.firstChild) document.body.removeChild(document.body.firstChild);
    jest.resetAllMocks();
});

it('loads on connection and verifies the selected reference', async () => {
    recent.mockResolvedValue([{ Id: 'row1', Display_Name__c: 'Example Trading',
        Entity_Type__c: 'Business', External_Id__c: 'BIZ-REVIEW' }]);
    verify.mockResolvedValue('Review');
    const root = mount();
    await settle();
    expect(recent).toHaveBeenCalledTimes(1);
    expect(root.querySelector('li').textContent).toContain('Example Trading');
    root.querySelector('[data-reference]').click();
    await settle();
    expect(verify).toHaveBeenCalledWith({ externalId: 'BIZ-REVIEW' });
    expect(root.querySelector('[role="status"]').textContent).toContain('Review');
});

it('shows load failures and recovers on refresh', async () => {
    recent.mockRejectedValueOnce({ body: { message: 'Access unavailable' } }).mockResolvedValueOnce([]);
    const root = mount();
    await settle();
    expect(root.querySelector('[role="alert"]').textContent).toBe('Access unavailable');
    root.querySelector('lightning-button').click();
    await settle();
    expect(root.querySelector('[role="alert"]')).toBeNull();
    expect(root.textContent).toContain('No onboarding records yet.');
});
