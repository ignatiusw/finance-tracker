# Can the family sign in on Databricks Free Edition?

Research for [issue #3](https://github.com/ignatiusw/finance-tracker/issues/3). Sources read on 2026-12-29. Nothing here was tested in a workspace.

## Answer

**Yes. The owner can add people to a Free Edition workspace, and those people can be given access to a Databricks App.** Hosting does not need to be reopened on this evidence, but run the [hands-on test](#hands-on-test) with one family member before building on it.

Three things to plan around:

1. **Five people is the published design size, and v1 allows for 2 to 6 Users.** No source says a sixth is blocked.
2. **Family members with the right level of access (`CAN USE`) probably cannot restart the app** after its 24-hour stop. The owner, or some automation, has to.
3. **Every sign-in is due to need a second factor from 15 April 2027**, so each person will need a passkey, security key or authenticator app.

## Documented facts

### Adding people

- Databricks says Free Edition "is designed for up to five people to share an account for a group project" ([Databricks blog, 26 Oct 2026](https://www.databricks.com/blog/how-teach-databricks-free-edition)). The post links to a video by the Databricks University Alliance channel, described as "Step by step how to add your hackathon teammates to your workspace on Databricks Free Edition" ([video, Mar 2026](https://www.youtube.com/watch?v=eA1SZvKiCfk); title and description read, video not watched).
- A Databricks employee wrote of Free Edition: "You can add a small number of collaborators to a single workspace" ([forum, Feb 2026](https://community.databricks.com/t5/administration-architecture/college-course-use-sharing-data-with-students/m-p/146742)).
- The Free Edition limits page gives no user cap ([limitations](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)). The general platform limit is at least 10,000 users per account ([resource limits](https://docs.databricks.com/aws/en/resources/limits)).
- Workspace admins add people without the account console: **Settings > Identity and access > Users > Manage > Add user > Add new**, then an email address. Databricks emails a confirmation. This also adds the person to the account ([manage users](https://docs.databricks.com/aws/en/admin/users-groups/users)).
- Workspace admins can remove someone from the workspace, but only account admins can delete them from the account ([manage users](https://docs.databricks.com/aws/en/admin/users-groups/users)). Free Edition has no account console or account-level APIs ([limitations](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)).

### Signing in

- Free Edition allows an emailed one-time code, Google or Microsoft. There is no SSO or SCIM ([limitations](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)).
- Microsoft sign-in to a workspace also asks for an emailed code ([email sign-in](https://docs.databricks.com/aws/en/security/auth/email-login#log-in)).
- Accounts using email or external sign-in will have MFA locked to required: new accounts from 15 January 2027, existing accounts from 15 April 2027. Each user must register a passkey, security key or authenticator app ([what's coming](https://docs.databricks.com/aws/en/release-notes/whats-coming#mfa-required-email-external-sign-in)).
- If someone loses their second factor, the documented bypass is granted by an account admin in the account console ([MFA](https://docs.databricks.com/aws/en/security/auth/mfa#grant-a-user-an-exception-to-bypass-mfa)).

### Workspace groups

- Workspace admins can create groups from **Settings > Identity and access > Groups > Manage > Add Group**, and manage the groups they create ([manage groups](https://docs.databricks.com/aws/en/admin/users-groups/manage-groups#add-group), [who can manage groups](https://docs.databricks.com/aws/en/admin/users-groups/groups#who-can-manage-groups)). The account console is not needed. These pages do not mention Free Edition.
- An app can be shared with a group as well as with individuals ([app permissions](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/permissions)).

### App permissions and restarting

From [app permissions](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/permissions):

| Level | What it allows |
| --- | --- |
| `CAN USE` | Run and interact with the app, but not modify or manage it |
| `CAN BUILD` | Edit, deploy, **start, stop** and delete the app, but not change its permissions |
| `CAN MANAGE` | Manage settings and permissions, edit and delete, plus everything in `CAN USE` |

- `CAN BUILD` is what an app's creator gets in the default App Space. The sharing dialog offers only `CAN USE` and `CAN MANAGE`. Workspace admins have `CAN MANAGE` on the default App Space ([App Spaces](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/app-spaces#default-sharing)).
- Apps cannot be public or anonymous ([app permissions](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/permissions)).
- Free Edition stops an app up to 24 hours after it was started, updated or redeployed. It can be restarted at any time ([limitations](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations)). A stopped app is not accessible ([key concepts](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/key-concepts)).
- The **Consumer access** entitlement lets someone open apps shared with them, but not create or edit apps ([entitlements](https://docs.databricks.com/aws/en/security/auth/entitlements)).

### How the app knows who is signed in

- The Databricks proxy adds `X-Forwarded-User` (identifier), `X-Forwarded-Email` and `X-Forwarded-Preferred-Username` to each request. They are absent in local development ([HTTP headers](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/http-headers)). None of the listed headers carries group membership.
- AppKit's database plugin identifies the caller from `X-Forwarded-User`, which holds the numeric workspace user ID, optionally followed by `@` and the workspace ID. This needs no user token or extra scopes. Its database connection always uses the app's own service principal ([AppKit source, `database.md`, "Caller identity"](https://github.com/databricks/appkit/blob/a4f5b65bf3f1398048b50986c15da34a2a487104/docs/docs/plugins/database.md)).
- Acting *as* the user is separate. It uses `X-Forwarded-Access-Token` and shows a one-time consent prompt per app and set of scopes ([app authorization](https://docs.databricks.com/aws/en/dev-tools/databricks-apps/auth#user-authorization)).

### On a phone

- Databricks has a Genie mobile app for iOS and Android that runs Databricks Apps and supports users with Consumer access. It says AppKit apps are optimised for mobile ([Genie on mobile](https://docs.databricks.com/aws/en/genie-one/mobile)). It uses the same sign-in as the browser ([mobile admin](https://docs.databricks.com/aws/en/genie-one/mobile-admin)).
- No official statement was found on how long an app's browser session lasts.

## Conflicting or weaker evidence

- **One user reported failure.** They granted a second email access to a Free Edition workspace, and signing in with it opened a new, empty workspace. A Databricks employee suggested the second person sign up for their own workspace. The thread has no confirmed cause ([forum, Oct 2026](https://community.databricks.com/t5/administration-architecture/unable-to-login-to-free-edition-databrick/td-p/174590)).
- **Another user succeeded in adding two people** as admins to a Free Edition workspace, then lost their own access. A Databricks employee treated it as a membership problem that one of the new admins could repair ([forum, Nov 2026](https://community.databricks.com/t5/data-governance/lost-original-workspace-admin-access-after-adding-two-users/td-p/177632)).
- **Restarting with `CAN USE`:** a third-party project reports that Databricks refuses it and `CAN_MANAGE` is needed ([databricks-app-waker](https://github.com/rajsmrliq/databricks-app-waker)). Not an official source.
- **Workspace membership:** the permissions page says account users can open an app without belonging to a workspace, while the [entitlements page](https://docs.databricks.com/aws/en/security/auth/entitlements#consumer-vs-account) says they cannot. Adding everyone to the workspace avoids the question.

## Inferences

- **"Five" looks like guidance, not an enforced cap.** It appears in a blog post and not on the limits page. A sixth User may work but is outside the published design.
- **Family members should get Consumer access and `CAN USE` only.** Making them admins just so they can restart the app would let them change or delete it, and remove the owner.
- **`CAN USE` cannot restart the app.** Official docs list start and stop only under `CAN BUILD`, and do not state the rule for `CAN USE` directly.
- **The 2027 MFA rule applies to Free Edition.** The notice does not name Free Edition, but describes exactly its sign-in methods. Because the bypass needs the account console, a lost second factor may have no self-service fix. Each person should register two.
- **Keep the app's own Groups in Lakebase.** The proxy sends no group membership, and family Groups have rules Databricks groups do not know about. One Databricks group is enough, to share the app.
- **Key Users on the ID in `X-Forwarded-User`, not on email.** Email is optional in AppKit. Whether the ID survives removing and re-adding someone is unverified.
- **Phone friction:** the first visit may involve choosing a sign-in method, fetching a code from email, registering a second factor and choosing between workspaces. Someone who already has their own Free Edition account is the likeliest to land in the wrong workspace.

## Hands-on test

Only a real workspace can confirm these. Use one family member's phone and a throwaway app with no real data that displays the forwarded user ID and email. Keep the results out of this repo if they contain names, emails or workspace URLs.

1. **Add a person.** As owner, open **Settings > Identity and access > Users > Manage > Add user > Add new**. Enter their email and select only **Consumer access**. *Confirms: Free Edition shows this path and the invitation arrives.*
2. **Create a group.** In the same tab, open **Groups > Manage > Add Group > Add new**, name it, then add the person under **Members**. *Confirms: groups work without the account console.*
3. **Share the app.** On the app's **Overview** page choose **Share**, pick the group, select `CAN USE`, and save.
4. **Sign in by phone.** In a private browser window on their phone, open the app URL directly and sign in with the exact email invited. Note every screen. Repeat with Google, Microsoft and the emailed code as relevant. *Confirms: they reach this app and not a new empty workspace, and which methods work.*
5. **Check identity.** Compare the displayed ID and email for the owner and the family member. *Confirms: they are distinct, and whether email is present.*
6. **Check the session.** Reopen the app in a normal phone browser after 1 hour, 1 day and 1 week. Then add it to the home screen and repeat. *Confirms: how often they must sign in.*
7. **Try the stopped app.** As owner, stop the app. On the phone, open its URL and look for any way to start it. Then, signed in as that person in the Databricks CLI, run `databricks apps start <app-name>`. *Confirms: what they see, and whether `CAN USE` can restart it.*
8. **Try the Genie mobile app.** Sign in and open the app from there. *Confirms: whether it is easier than the browser.*
9. **Add everyone.** Repeat step 1 up to the real family size, including a sixth person if there is one. *Confirms: whether five is enforced.*
10. **Remove and re-add.** Remove the test person from the workspace, check that the app refuses them, add them again and compare the ID from step 5. *Confirms: whether the ID is stable.*
