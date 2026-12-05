# Customer Bank 360 integration showcase

Build a synthetic customer onboarding intake for Business and Individual customers. Reuse the two existing users as persona testers if their owners and the org admin approve. Keep their existing license, profile, and assignments intact when adding the project permission sets. Do not change active production identities for the demo. A third identity is optional for a future machine-to-machine integration and depends on available licensing.

## Build order

1. Deploy the private Customer Onboarding object, persona permissions, and inbound Apex REST contract to a development org. Use two OAuth sessions in Postman to prove the persona boundaries.
2. Deploy the deterministic verification stub behind HTTPS. Configure an External Credential and Named Credential in Salesforce. Verify from both Postman and Lightning.
3. Validate Apex in the development org, run LWC tests, and execute the Postman collection. Capture deployment results and synthetic request and response examples for the showcase.
4. Create a private GitHub repository and connect it to DevOps Center. Use a work item branch from the first pipeline stage for development, an integration or UAT branch for demo acceptance, and protected `main` for releases. Review the PR, pass validation, promote through DevOps Center, and tag the accepted demo release. Use Apex and LWC tests plus Postman as the release evidence.

## API contract

Base path is `/services/apexrest/bank360/v1/onboardings/`. All requests require Salesforce OAuth and an assigned onboarding permission set. Responses are JSON. Individual and Business have separate custom permissions, and records use private sharing and user-mode access.

| Request | Body | Success | Expected failures |
| --- | --- | --- | --- |
| POST base | `{"externalId":"BIZ-001","entityType":"Business","displayName":"Example Trading"}` | 201 with an onboarding response | 400 invalid input, 403 wrong persona, 409 ID already registered |
| GET base + BIZ-001 | No body | 200 with the onboarding response | 400 invalid ID, 404 missing or inaccessible |
| POST base + BIZ-001/verification | No body | 200 with `externalId` and `decision` | 400 unexpected body, 404 missing or inaccessible, 503 provider unavailable or invalid response |

An onboarding response contains `externalId`, `entityType`, and `displayName`. Errors contain `code` and `message`. Salesforce can return its own 401 or 403 before Apex executes. IDs are uppercase normalized, unique across personas, and must be 1–40 characters using letters, digits, underscores, or hyphens. Verification sends the synthetic reference and persona only. The stub returns `Review` for IDs ending in `-REVIEW`, simulates an outage for IDs ending in `-UNAVAILABLE`, and returns `Clear` otherwise. Verification is performed on demand and is not persisted in this release.

## Acceptance

- Each persona registers, reads, and verifies its own record and cannot read the other persona's record.
- Postman demonstrates 201, 200, 400, 403, 404, 409, and 503 using the same contract.
- Lightning loads recent records on connection, supports refresh and verification, and displays loading, empty, and error states.
- Deployment validation includes Apex tests for success, isolation, input errors, duplicate IDs, and mocked provider failures. The release also requires a live Postman smoke run against the configured stub.

## Salesforce references

- [Salesforce Skills library](https://github.com/forcedotcom/sf-skills) and [Apex generation guidance](https://github.com/forcedotcom/sf-skills/blob/main/skills/platform-apex-generate/SKILL.md)
- [Named Credentials for Apex](https://developer.salesforce.com/docs/platform/apex-dev/references/apex-dev/apex-callouts-named-credentials.html)
- [DevOps Center Developer Guide](https://resources.docs.salesforce.com/latest/latest/en-us/sfdc/pdf/devops_center_dev.pdf)
