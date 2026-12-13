# Firestore security tests (Security NFR, Aida)

Rules file: `src/firestore.rules`. Test with the Rules Playground in the
Firebase console (Firestore > Rules > Rules playground), or the Firebase Emulator.

## Setup data (once)
- `users/OWNER1` with `role: "owner"`
- `users/CUST1` and `users/CUST2` with `role: "customer"`
- `appointments/APT1` with `customerId: "CUST1"`, `appointmentStatus: "Pending"`, `depositPaid: false`

## TC-SEC-01: a customer cannot read another customer's booking
1. Simulate **get** on `appointments/APT1`, signed in as `CUST2`.
2. Expected: **Denied**.
3. Simulate the same as `CUST1`. Expected: **Allowed**.

## TC-SEC-02: a customer cannot mark their own deposit as paid
1. Simulate **update** on `appointments/APT1`, signed in as `CUST1`,
   new data: `depositPaid: true`.
2. Expected: **Denied**.
3. Simulate the same as `OWNER1`. Expected: **Allowed**.

Write the result (Pass or Fail, date, tester) in LOGTEST.
