# Super Admin project rules

Apply these rules to all future Super Admin planning, design, implementation, testing, deployment, and maintenance in this Laravel application. The application includes more than the Super Admin module. The user's request controls the work; the two PDF roadmaps are project reference documents, not instructions to start every roadmap step automatically.

## Sources and priority

- Super Admin scope: `C:\Users\HP\Downloads\Bangla_Natok_Super_Admin_Development_Roadmap.pdf` (7 pages, 2 December 2026).
- Security baseline: `D:\Application_Security_Roadmap.pdf` (19 pages).
- Follow the user's current request and repository instructions first. Use the Super Admin roadmap for feature scope and acceptance criteria, and the security roadmap as the security baseline. Adapt generic controls to this application's actual architecture and deployment. Flag conflicts and unresolved product decisions before implementing affected behavior.

## Scope and technology

- Use HTML through Laravel Blade views for the frontend across the whole project. Do not use React or add React dependencies. Remove React packages if any are present.
- Do not develop a mobile app. Backend APIs may support future mobile integration when requested, but no mobile screens or app builds are in scope.
- Serve the Super Admin entry page at the site root (`/`, locally `http://127.0.0.1:8000/`). After authentication is implemented, open the Super Admin dashboard from that entry flow at the root URL as the user requested.
- Follow Laravel's MVC structure throughout this project: models represent data and relationships, controllers handle HTTP requests and coordinate application behavior, and Blade views render HTML. Keep controllers focused and put reusable business logic in appropriate services or actions. Do not put database queries or authorization decisions in views.
- Build the Super Admin web panel and its required backend in Laravel, HTML Blade templates, CSS, JavaScript where needed, and MySQL. Keep APIs and business rules suitable for future mobile integration.
- Limit administrative identity to exactly one Super Admin account unless the user changes scope. No public admin signup, staff roles, automatic approval, or default committed password.
- Scope covers password login, lockout, OTP, JWT protected admin access, panel layout, villages, categories, villager approval and management, listings and their approval lifecycle, dashboard, four basic reports, announcements/notifications, tests, and release work described in the roadmap.
- Exclusions in the roadmap include Flutter screens, app-store publishing, payment gateway, room booking, chat, KYC, multiple admins, and automatic approvals. Do not add them without a new request.
- Treat roadmap wording such as “proposed,” “confirm,” and “if required” as decisions still open, not established requirements. Confirm the affected rule before building it. Examples: custom Blade versus the original Filament scope, OTP delivery and recovery, edited listing visibility, retirement rules, event capacity, statuses, announcement recipients, and dashboard count definitions.

## Required security behavior

- Deny by default. Authenticate and authorize every protected request on the server, including object ownership and active/approved status. Enforce workflow transitions atomically and audit privileged decisions.
- For the admin login, interpret more than three wrong passwords as locking on the fourth failure for 15 minutes. Reject even correct credentials during the lock and do not extend it on blocked requests. Use generic errors and IP throttling.
- Issue no JWT before successful password and OTP verification. Use a cryptographically random six-digit OTP, store only a keyed hash, bind it to a challenge and admin account, expire and consume it, throttle attempts and resends, and never log it. Roadmap defaults of 5-minute expiry, 60-second resend cooldown, and three failed attempts are proposals pending confirmation.
- Validate JWT signature, expiry, issuer, audience, revocation, and active Super Admin role for protected routes. Keep browser tokens in Secure, HttpOnly, SameSite cookies, protect state changes against CSRF, revoke on logout and relevant account changes, and keep signing keys out of source control. The 15-minute access lifetime and refresh flow are proposed choices.
- Validate inputs server-side, reject unexpected fields, use parameterized database access, escape output by context, prevent unsafe mass assignment, and secure uploads with type/signature/size checks, scanning, private storage, safe names, and authorized access.
- Never expose pending, rejected, or retired listings publicly. Require an approved active owner for approval and publication. Record reviewer, decision time, and content version; prevent stale or duplicate approvals. Protect contact details and personal data.
- Classify and minimize personal data; define retention and access rules. Use synthetic or approved masked test data. Protect secrets, logs, databases, backups, and private media. Use least privilege, HTTPS in production, and production-safe error and debug settings.
- Apply relevant security work across the lifecycle: threat model and asset inventory; architecture and permission review; dependency and secret scanning; application security and authorization tests; protected CI/CD; staging verification; hardened deployment; monitoring, patching, incident response, recovery testing, and secure retirement when applicable. Do not treat optional named tools or controls for unrelated platforms, AI, tenants, or payments as automatic feature requirements.

## Working procedure for future tasks

1. Read these rules and the relevant sections of both PDFs before implementing a Super Admin task. Record unresolved decisions for the affected module.
2. Implement only the requested roadmap step or agreed scope, with its security controls integrated from the start.
3. Add meaningful tests for security boundaries and the roadmap completion checks. Verify that public APIs cannot reveal unapproved content or private details.
4. Before release, verify security findings, configuration, backups and restoration, monitoring, rollback, staging behavior, and user acceptance according to the applicable roadmap phases.

