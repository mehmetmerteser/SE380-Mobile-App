# Constructly Firestore schema

This document records the first database design for the Constructly MVP.

## Collections

### `users/{userId}`

- `name`: display name
- `email`: account e-mail
- `role`: `admin` or `worker`
- `projectIds`: projects visible to the user

### `projects/{projectId}`

- `name`, `location`
- `memberIds`: authorized users
- `budget`
- `createdAt`

Each project contains the following subcollections:

- `apartments`: apartment/block, floor, status and budget data
- `financialRecords`: general costs, supplier payments and worker wages
- `supplierDebts`: total, paid and remaining supplier balances
- `workerPayments`: work period, daily wage, work days and payment status
- `workerTasks`: assigned worker, task details, location, due date, priority and
  progress status (`assigned`, `inProgress` or `completed`), plus the assigning
  administrator's id and display name
- `workerAttendance`: daily check-in and check-out records
- `workerReports`: daily work summaries and blockers submitted by workers
- `materialRequests`: material, quantity, note and approval status
- `workerIssues`: safety, technical and quality issue reports
- `announcements`: administrator announcements visible to project members

## Access model

Authenticated project members can read project information. Only administrators
can write project, apartment and financial data. A worker can update only the
status and update timestamp of a task assigned to their own account. Workers can
create their own attendance, report, material-request and issue records but
cannot approve or edit management data. A user cannot promote their own role.
These constraints are represented in `firestore.rules`.

## Live configuration

Android and web use the team's `constructly-se380` Firebase project. An
authenticated administrator can create the first project in the application;
the owner is added to both `projects.memberIds` and `users.projectIds`. Project
members then receive live apartment, financial, supplier and worker data through
Firestore snapshot streams. Do not commit service-account keys, passwords,
signing keys or local environment files.
