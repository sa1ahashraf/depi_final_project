# Mosaed – Smart Pharmacy Platform

## 1. Project Overview

Mosaed is a cross-platform mobile application developed using Flutter and Firebase. It aims to connect customers with pharmacies through a centralized platform that simplifies medicine discovery, pharmacy browsing, and order management.

The application provides two main user roles:

- **Customer:** Can discover pharmacies, search for medicines, manage a shopping cart, place orders, track orders, and communicate with pharmacies.
- **Pharmacy:** Can manage pharmacy information, maintain medicine inventory, receive customer orders, and communicate with customers.

Mosaed is developed as part of the Digital Egypt Pioneers Initiative (DEPI).

## 2. Problem Statement

Finding medicines and checking their availability across different pharmacies can be inconvenient and time-consuming.

Customers often need to contact multiple pharmacies or visit different locations to find the required medicines. Pharmacies also need an efficient way to manage inventory, receive orders, and communicate with customers.

Mosaed addresses these challenges by providing a centralized digital platform that connects customers with pharmacies and facilitates the medicine discovery and ordering process.

## 3. Project Objectives

The main objectives of Mosaed are:

- Simplify medicine discovery.
- Help customers find nearby pharmacies.
- Display medicine availability based on pharmacy inventory.
- Provide an organized shopping and checkout experience.
- Support order management and tracking.
- Enable communication between customers and pharmacies.
- Provide pharmacies with digital inventory and order management capabilities.

## 4. Target Users

### 4.1 Customers

Customers use Mosaed to:

- Discover nearby pharmacies.
- Search for medicines.
- Browse pharmacy catalogs.
- Check medicine availability.
- Add medicines to the shopping cart.
- Place orders.
- Track order status.
- Communicate with pharmacies.
- Manage personal account information.

### 4.2 Pharmacies

Pharmacies use Mosaed to:

- Register pharmacy information.
- Submit registration details for approval.
- Manage pharmacy information.
- Manage medicine inventory and stock quantities.
- Receive and manage customer orders.
- Communicate with customers.

## 5. Main Features

### Customer Features

| Feature | Description |
|---|---|
| Authentication | Customer registration and login using Firebase Authentication. |
| Pharmacy Discovery | Discover pharmacies based on customer location. |
| Medicine Search | Search for medicines across pharmacy catalogs. |
| Pharmacy Details | Browse pharmacy information and available medicines. |
| Shopping Cart | Add, remove, and manage selected medicines. |
| Multi-Pharmacy Cart | Organize cart items according to their associated pharmacies. |
| Checkout | Submit orders through the checkout process. |
| Order Tracking | View order information and status. |
| Conversations | Communicate with pharmacies. |
| Customer Profile | View and manage personal account information. |

### Pharmacy Features

| Feature | Description |
|---|---|
| Pharmacy Registration | Submit pharmacy information for registration. |
| Pharmacy Approval | Support the pharmacy approval process. |
| Inventory Management | Manage medicine quantities and availability. |
| Medicine Management | Maintain pharmacy medicine catalogs. |
| Order Management | View and manage customer orders. |
| Customer Communication | Communicate with customers through conversations. |

Feature availability depends on the current implementation status of the application.

## 6. Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile application development. |
| Dart | Main programming language. |
| Firebase Authentication | User authentication and identity management. |
| Cloud Firestore | Cloud database for application data. |
| flutter_bloc / Cubit | Application state management. |
| GoRouter | Declarative navigation and routing. |
| Git | Version control. |
| GitHub | Source code hosting and team collaboration. |

The project may include additional Flutter packages for specific functionality. The complete dependency list is maintained in `pubspec.yaml`.

## 7. Software Architecture

### 7.1 Architectural Approach

Mosaed follows a **Feature-First Architecture** with separation of presentation, state management, and data-related responsibilities.

Instead of organizing the entire application by technical layer, the project is organized around its main business features.

Each feature contains the components responsible for its own functionality.

This approach provides:

- Better code organization.
- Separation of responsibilities.
- Easier feature development.
- Improved maintainability.
- Reduced dependency between unrelated features.
- Better collaboration between team members.

The application uses Cubit for state management and Firebase services for backend operations.

The project should not be classified as strict Clean Architecture unless all its layers and dependency rules are implemented accordingly.

### 7.2 High-Level Architecture

The main application data flow is:

```text
                  Flutter Application
                          |
                          |
                  Presentation Layer
                          |
                          |
                    Cubit / State
                          |
                          |
                  Data Access Layer
                          |
                          |
                   Firebase Services
                          |
              +-----------+-----------+
              |                       |
       Firebase Auth             Cloud Firestore
              |                       |
       User Identity             Application Data
```

### 7.3 Presentation Layer

The Presentation Layer is responsible for displaying the application interface and handling user interactions.

It includes:

- Screens.
- Reusable feature-specific widgets.
- Forms and input validation.
- Loading indicators.
- Error and success feedback.
- UI state rendering.

Screens should focus on displaying data and forwarding user actions to the corresponding Cubit.

Firebase operations and complex business logic should not be implemented directly inside UI widgets.

### 7.4 State Management Layer

Mosaed uses Cubit from the `flutter_bloc` package.

Cubit manages the state of individual features and separates application logic from the presentation layer.

For example, the authentication flow can be represented as:

```text
User Action
    |
    v
Authentication Screen
    |
    v
Authentication Cubit
    |
    v
Firebase Authentication
    |
    v
Cubit Emits New State
    |
    v
UI Updates Automatically
```

Typical states include:

| State | Responsibility |
|---|---|
| Initial | Initial feature state. |
| Loading | An operation is in progress. |
| Success | The requested operation completed successfully. |
| Failure | An operation failed and provides an error message. |

The UI observes Cubit states and updates accordingly.

This approach improves separation of concerns and makes feature behavior easier to maintain and test.

### 7.5 Data Access Layer

The data-related components are responsible for communication with external services and retrieving or updating application data.

Firebase integration is reused through the project's existing services.

Typical responsibilities include:

- Reading Firestore documents.
- Creating and updating documents.
- Querying application data.
- Handling Firebase Authentication operations.
- Mapping Firestore data into application models.
- Handling exceptions and data-related errors.

Where repositories exist, they provide an additional abstraction between Cubits and external data sources.

### 7.6 Backend Layer

Mosaed uses Firebase as its backend infrastructure.

**Firebase Authentication**

Responsible for:
- User registration.
- User login.
- User identity.
- Authentication session management.
- Password-related authentication operations.

**Cloud Firestore**

Responsible for storing application data such as:
- User information.
- Pharmacy information.
- Medicine catalog data.
- Pharmacy inventory.
- Customer orders.
- Conversations.
- Messages.
- Reviews, when implemented.

Firestore provides cloud-hosted document storage and real-time data synchronization.

## 8. Project Directory Structure

The application follows a feature-oriented directory organization.

The following represents the intended architectural organization. Exact directory names should remain consistent with the current source code.

```text
lib/
│
├── core/
│   ├── routing/
│   ├── services/
│   ├── theme/
│   ├── constants/
│   ├── utils/
│   └── widgets/
│
├── features/
│   │
│   ├── authentication/
│   │   ├── presentation/
│   │   │   ├── screens/
│   │   │   ├── widgets/
│   │   │   └── cubit/
│   │   └── data/
│   │
│   ├── customer/
│   │   ├── home/
│   │   ├── pharmacy_details/
│   │   ├── cart/
│   │   ├── checkout/
│   │   ├── orders/
│   │   ├── chat/
│   │   └── profile/
│   │
│   └── pharmacy/
│       ├── dashboard/
│       ├── inventory/
│       ├── orders/
│       └── ...
│
├── firebase_options.dart
├── app.dart
└── main.dart
```

### Directory Responsibilities

| Directory | Responsibility |
|---|---|
| `core/` | Shared application functionality and reusable components. |
| `core/routing/` | Application navigation and route configuration. |
| `core/services/` | Shared services such as Firebase integration. |
| `core/theme/` | Application colors, typography, and theme configuration. |
| `features/authentication/` | Registration, login, and authentication functionality. |
| `features/customer/` | Customer-facing application features. |
| `features/pharmacy/` | Pharmacy-facing application features. |
| `main.dart` | Application entry point and initialization. |
| `app.dart` | Main application widget and application-level configuration. |

## 9. Database Design

Mosaed uses Cloud Firestore as its primary cloud database.

Firestore stores data as collections and documents.

The main application entities include:

| Entity | Description |
|---|---|
| Users | Stores customer and pharmacy user information. |
| Pharmacies | Stores pharmacy information and approval details. |
| Medicines | Stores medicine catalog information. |
| Orders | Stores customer order information. |
| Chats | Stores conversations between customers and pharmacies. |
| Messages | Stores individual messages inside conversations. |
| Reviews | Stores customer reviews and pharmacy ratings, when implemented. |

### 9.1 User Data

User documents are associated with Firebase Authentication UIDs.

Typical user information includes:

- User ID.
- Name.
- Email.
- Phone number.
- Role.
- Profile image URL.
- Account status.
- Creation timestamp.

### 9.2 Pharmacy Data

Pharmacy documents contain pharmacy-related information, such as:

- Pharmacy name.
- Owner ID.
- Contact information.
- Address.
- Geographical coordinates.
- Approval status.
- Active status.

### 9.3 Order Data

Order documents represent customer purchases.

They may include:

- Customer ID.
- Pharmacy ID.
- Order items.
- Item quantities.
- Total amount.
- Payment method.
- Order status.
- Creation timestamp.

### 9.4 Conversation Data

The conversation system connects customers and pharmacies.

A conversation contains participant information and its associated messages.

Each message includes information such as:

- Sender ID.
- Sender role.
- Message content.
- Creation timestamp.
- Read status.

The exact Firestore schema is defined by the application's implementation.

## 10. Application Navigation

Mosaed uses GoRouter for application navigation.

The application supports different navigation experiences based on the authenticated user's role.

The main user roles are:

- Customer.
- Pharmacy.

The application uses authentication and stored user information to determine the appropriate application experience.

### Customer Navigation

The customer navigation provides access to:

- Profile.
- Home.
- Conversations.

### Pharmacy Navigation

The pharmacy navigation provides access to pharmacy-related functionality, such as:

- Pharmacy account.
- Dashboard.
- Conversations.

The navigation structure is designed to keep customer and pharmacy experiences separate while reusing shared application functionality.

## 11. UI and UX Design System

Mosaed follows a consistent visual identity designed for a healthcare-related mobile application.

### Color Palette

| Color | Hex Value | Usage |
|---|---|---|
| Primary Green | `#0D5C52` | Primary actions and branding. |
| Secondary Green | `#0F766E` | Secondary actions and components. |
| Mint | `#14B8A6` | Highlights and interactive elements. |
| Amber | `#F59E0B` | Attention and status indicators. |
| Background | `#FAFCFC` | Main application background. |
| Surface | `#F0F5F4` | Cards and secondary surfaces. |
| Text | `#13201E` | Main text color. |

### Design Principles

- Arabic language support.
- Right-to-left layout.
- Consistent typography.
- Reusable interface components.
- Clear navigation.
- Responsive mobile layouts.
- Consistent spacing and visual hierarchy.

## 12. Installation and Setup

### Prerequisites

Before running the project, install:

- Flutter SDK.
- Dart SDK.
- Android Studio or Visual Studio Code.
- Android SDK.
- Git.
- A configured Firebase project.

### Step 1: Clone the Repository

```bash
git clone https://github.com/sa1ahashraf/depi_final_project.git
```

### Step 2: Navigate to the Project

```bash
cd depi_final_project
```

### Step 3: Install Dependencies

```bash
flutter pub get
```

### Step 4: Configure Firebase

Install FlutterFire CLI:

```bash
dart pub global activate flutterfire_cli
```

Configure Firebase:

```bash
flutterfire configure
```

Select the Firebase project and the required platforms.

Ensure that Firebase Authentication and Cloud Firestore are configured in the Firebase Console.

### Step 5: Run the Application

```bash
flutter run
```

## 13. Firebase Configuration

The application requires Firebase configuration before it can run correctly.

### Authentication

Enable the authentication providers required by the current application implementation in Firebase Console.

### Cloud Firestore

Create or configure the Firestore database and apply the required security rules.

### Security Rules

Firestore security rules must enforce:

- Authenticated access.
- User data ownership.
- Role-based access control.
- Pharmacy authorization.
- Order ownership.
- Conversation participant authorization.
- Restrictions on sensitive data modifications.

Never use unrestricted Firestore rules in a production environment.

Do not commit service account private keys or other sensitive credentials to the repository.

## 14. Development Workflow

The project uses Git and GitHub for source control and team collaboration.

### Branching Strategy

The project uses the following branch structure:

| Branch | Purpose |
|---|---|
| `main` | Stable application version. |
| `develop` | Integration branch for ongoing development. |
| `feature/*` | Individual feature development. |

### Creating a Feature Branch

```bash
git switch develop
git pull origin develop
git switch -c feature/feature-name
```

### Publishing Changes

```bash
git add .
git commit -m "feat: describe your changes"
git push -u origin feature/feature-name
```

Feature branches should be merged into `develop` through Pull Requests after reviewing and testing the changes.

The `main` branch is reserved for stable releases.

## 15. Testing and Code Quality

Before submitting changes, developers should run:

### Dart Formatting

```bash
dart format .
```

### Static Analysis

```bash
flutter analyze
```

### Automated Tests

```bash
flutter test
```

New features should include appropriate tests for business logic, state management, and data handling whenever possible.

## 16. Future Improvements

Potential future improvements include:

- Enhanced pharmacy location discovery.
- Improved medicine search and filtering.
- Push notifications for order updates.
- Expanded pharmacy inventory tools.
- Advanced customer reviews and ratings.
- Additional payment options.
- Improved analytics and reporting.
- Expanded automated testing.

These are potential improvements and should not be interpreted as currently implemented functionality.

## 17. Project Information

**Project Name:** Mosaed

**Project Type:** Cross-Platform Mobile Application

**Development Framework:** Flutter

**Backend:** Firebase

**State Management:** Cubit / flutter_bloc

**Navigation:** GoRouter

**Program:** Digital Egypt Pioneers Initiative (DEPI)

**Repository:** https://github.com/sa1ahashraf/depi_final_project

## 18. License

This project was developed for educational purposes as part of the Digital Egypt Pioneers Initiative.

Any future public distribution should include an appropriate license selected by the project owners.