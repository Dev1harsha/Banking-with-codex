# Setup and demo

## 1. Salesforce users

1. In Setup → Users, choose two existing users whose owners can sign in for the demo. Verify that their profiles and licenses allow API access. Leave their existing profiles, licenses, and account details in place.
2. After deployment, open Setup → Permission Sets. Assign **Bank 360 Business** to the Business persona and **Bank 360 Individual** to the Individual persona. Keep the two assignments separate. Grant Salesforce API access through the org's approved permission model where needed.
3. Add **Bank 360 Onboarding** to a Lightning app or home page in Lightning App Builder. Activate it for the demo audience. Use both user sessions to check visibility. Existing admin grants such as View All Data still apply to native Salesforce access, so use ordinary eligible profiles when demonstrating private sharing.

## 2. Outbound provider and Named Credential

1. Host `stub/server.mjs` with Node.js 22+ behind an HTTPS endpoint Salesforce can reach. Start it with `node stub/server.mjs`. Set `BANK360_STUB_KEY` in your host's secret settings to a cryptographically random value of at least 32 characters. The app uses `PORT` or 8080.
2. In Salesforce Setup → Named Credentials → External Credentials, create **Bank360 Verification** with API name `Bank360_Verification_External` and protocol **Custom**. Create a named principal called `VerificationService`, sequence 1, and add an authentication parameter named `ApiKey` with the stub secret.
3. On the external credential, add the custom header `X-Bank360-Key` with formula `{!$Credential.Bank360_Verification_External.ApiKey}`.
4. Create a modern Named Credential with API name `Bank360_Verification`, the HTTPS base URL with no `/verify` suffix, and the external credential above. Disable Generate Authorization Header. Enable formula evaluation in HTTP headers if the option is required for your configuration.
5. In a separate permission set, grant External Credential Principal Access to `VerificationService`. Assign it to both persona users. Configure this per environment and keep all credentials out of Git and Postman exports.

## 3. Inbound OAuth and Postman

1. In Setup → External Client App Manager, use an approved External Client App for this demo. Enable OAuth browser Authorization Code with PKCE, register the exact callback URL shown by your Postman OAuth setup, and use the Salesforce API scope `api`. Grant access to both persona users through the app policy. For a public PKCE client, disable the client secret requirement for the web-server flow if your org policy permits it.
2. In Postman OAuth settings, use **Authorization Code (With PKCE)** with SHA-256. Use your Salesforce My Domain followed by `/services/oauth2/authorize` and `/services/oauth2/token` as the authorization and token URLs. Use the app's Consumer Key as the client ID. Sign in once as each user, using separate browser sessions to avoid reusing a login. Store tokens in local-only sensitive environment variables. [Salesforce Postman PKCE example](https://developer.salesforce.com/docs/platform/hosted-mcp-servers/guide/postman.html)
3. Import `postman/Bank360.postman_collection.json`. Set `instanceUrl` to the OAuth response's instance URL with no trailing slash, and set `businessToken` and `individualToken` to their respective access tokens. Run the full collection in order, starting with **Register business**. The first request generates unique references for the run.
4. Open Lightning as each persona, show the matching record, and click **Verify**. Show the Business **Review** result, Individual **Clear** result, cross-persona **404**, and provider **503** from the collection. Use only synthetic data in screenshots.

## 4. GitHub and release pipeline

1. Use the supplied `Dev1harsha/Banking-with-codex` GitHub repository. Add reviewers and grant Salesforce DevOps Center access to the repo. Publish only synthetic demo source and placeholders. [Set up DevOps Center for GitHub](https://help.salesforce.com/s/articleView?id=sf.devops_center_configure.htm&language=en_US&type=5)
2. Push the Salesforce DX scaffold to `main`, then wire the implementation branch into a DevOps Center work item. In DevOps Center, connect the repository, a supported development environment, a UAT stage, and a separate release environment. Use DevOps Center's stage branches. A single Developer Edition org is enough for the direct demo and needs additional environments to demonstrate promotion.
3. Review the implementation pull request and validate the deployment. Use `sf project deploy start --dry-run --source-dir force-app --target-org <alias> --test-level RunSpecifiedTests --tests Bank360IntegrationTest`. For LWC tests on Windows, run `npm.cmd ci --ignore-scripts` and `npm.cmd run test:unit -- -- --runInBand`. Archive the Apex result and the Postman collection run. Keep Agentforce Testing Center for Agentforce scenarios.
4. Promote the work item via UAT to the release stage after sign-off, then tag `v0.1.0`. Configure credentials and page activation for each target before the post-deploy smoke test.
