# Customer Bank 360

Read [the build plan](docs/BUILD-PLAN.md) and [the setup and demo runbook](docs/RUNBOOK.md) before changing the integration. Update Postman examples and automated tests with any API contract changes.

Retain the repository's Salesforce DX source layout. Keep inbound routing, sharing-aware data access, and outbound callouts in separate classes. Use user-mode SOQL and DML, private sharing, explicit persona permissions, and stable JSON contracts. Use synthetic data and keep environment URLs, tokens, and secrets out of source control. Validate Apex in the selected development org, use HTTP mocks in tests, and confirm both personas in Postman before promotion.

Use the official Salesforce skills that match the change. [Apex](https://github.com/forcedotcom/sf-skills/blob/main/skills/platform-apex-generate/SKILL.md) · [Apex tests](https://github.com/forcedotcom/sf-skills/blob/main/skills/platform-apex-test-generate/SKILL.md) · [LWC](https://github.com/forcedotcom/sf-skills/blob/main/skills/experience-lwc-generate/SKILL.md) · [Deployment](https://github.com/forcedotcom/sf-skills/blob/main/skills/platform-metadata-deploy/SKILL.md)
