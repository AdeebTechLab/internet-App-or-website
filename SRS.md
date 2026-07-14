# Software Requirements Specification (SRS)
## FiberConnect - ISP Customer Portal App

### 1. Introduction
**1.1 Purpose:**
The purpose of this document is to specify the software requirements for the "FiberConnect" mobile application. The app serves as a self-service customer portal for Internet Service Provider (ISP) subscribers to manage their internet connection, view billing history, submit support tickets, and update their profile.

**1.2 Scope:**
FiberConnect is a mobile application built using Flutter. It will allow users to:
- Authenticate (Login/Signup).
- View their current connection status and internet speed on a dashboard.
- Check current package details and quick actions (e.g., pay bill, upgrade).
- View their transaction and payment history.
- Contact support via live chat, call, or ticket submission.
- Manage their account and application settings.

---

### 2. Overall Description
**2.1 User Characteristics:**
The target audience consists of standard internet users ranging from tech-savvy individuals to normal household users. The UI must be highly intuitive, following a modern glassmorphism aesthetic to ensure ease of use.

**2.2 Operating Environment:**
- **Frontend:** Flutter (cross-platform for Android & iOS).
- **Backend (Phase 1):** Mock Data / Provider State Management.
- **Backend (Phase 2):** Node.js API with MongoDB Database.

---

### 3. System Features & Functional Requirements

**3.1 Authentication Module**
- **FR 1.1:** The system shall allow users to create an account by providing Full Name, Mobile Number, Email, Address, and Password.
- **FR 1.2:** The system shall allow users to log in using their Email/Customer ID and Password.
- **FR 1.3:** The system shall support "Remember Me" functionality.

**3.2 Dashboard Module**
- **FR 2.1:** The dashboard shall display the user's active connection status (e.g., Active/Inactive) in real-time.
- **FR 2.2:** The dashboard shall display the current subscribed package details (Name, Speed, Price).
- **FR 2.3:** The dashboard shall provide quick action buttons (Pay Bill, Upgrade, Network Settings).
- **FR 2.4:** The dashboard shall display recent alerts (e.g., upcoming maintenance or due bills).

**3.3 Billing & History Module**
- **FR 3.1:** The system shall display a list of past transactions/payments.
- **FR 3.2:** Each transaction record must show the Package Name, Date, Amount, and Payment Status (Paid/Pending).

**3.4 Support Module**
- **FR 4.1:** The system shall provide a search bar for the Help Center.
- **FR 4.2:** The system shall categorize issues (Network, Billing, Account).
- **FR 4.3:** The system shall allow users to view Frequently Asked Questions (FAQs).
- **FR 4.4:** The system shall provide quick contact options (Call Support, Submit Ticket).

**3.5 Profile Module**
- **FR 5.1:** The system shall display the user's avatar, name, and package tier.
- **FR 5.2:** The system shall allow the user to manage notifications and biometric login settings.
- **FR 5.3:** The system shall allow the user to log out of the application securely.

---

### 4. Non-Functional Requirements
**4.1 Performance:**
The app should load the dashboard within 2 seconds. Transitions between tabs must be instant.
**4.2 Usability:**
The app must be "pixel-perfect" according to the provided Stitch UI Design, incorporating glassmorphism and the Poppins/Inter typography.
**4.3 Security:**
User passwords must be securely hashed on the backend. The app should not store raw passwords locally.

---

### 5. Future Enhancements (Phase 2)
- Integration with MongoDB via Node.js API for real data persistence.
- Live Speed Test integration.
- Push notifications via Firebase Cloud Messaging (FCM).
