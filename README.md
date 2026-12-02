# Automated MSME Resource and Ledger Optimization System

## Customized ERP Application for Building Materials Businesses

An integrated Enterprise Resource Planning (ERP) solution developed to digitize and streamline business operations for a building materials distribution business. The application brings inventory, sales, purchases, customer management, financial records, and multi-branch operations together in a unified platform.

---

##  Project Overview

This project focuses on solving real-world operational challenges faced by small and medium-sized building materials businesses.

The development process involved direct interaction with a real-world client, understanding business requirements, identifying operational challenges, and translating those requirements into a customized software solution.

The system is designed to reduce manual record-keeping, improve inventory visibility, simplify financial tracking, and provide better coordination between business branches.

##  Key Features

## 1. Dashboard
- Overview of daily business activities.
- Daily sales and payment summaries.
- Quick access to frequently used operations.
- Branch-based business overview.

## 2. Customer Management
- Centralized customer records.
- Customer categorization and profile management.
- Customer site management.
- Customer transaction history.

## 3. Customer Ledger
- Credit sales and payment tracking.
- Outstanding balance management.
- Customer-wise financial history.
- Support for payments and installments.

## 4. Sales & Invoicing
- Sales transaction management.
- Invoice generation.
- Cash, UPI, credit, and Cash on Delivery payment workflows.
- Sales history and payment status tracking.

## 5. Inventory Management
- Centralized product management.
- Branch-wise stock tracking.
- Stock availability monitoring.
- Inventory transaction history.
- Stock receipt management.

## 6. Orders & Deliveries
- Order creation through sales workflows.
- Delivery status management.
- Pending, dispatched, and delivered order tracking.
- Delivery address management.

## 7. Purchase & Supplier Management
- Supplier management.
- Purchase recording.
- Purchase item tracking.
- Stock updates through stock receipts.

## 8. Multi-Branch Management
- Management of multiple business branches.
- Separate inventory records for each branch.
- Branch-wise daily financial records.
- Shared customer and product information.
- Inter-branch stock transfers with an acceptance workflow.

## 9. Additional Business Operations
- Sales return management.
- Expense tracking.
- Labour transaction management.
- Daily cash book and financial activity tracking.

---

##  Technology Stack

- Frontend: Flutter, Dart, Material Design 3
- State Management: Provider
- Navigation: GoRouter
- Backend: Node.js, Express.js
- Database: MongoDB, Mongoose
- Authentication: JWT
- API Communication: REST APIs
- Version Control: Git & GitHub
- Development Tools: VS Code, Postman, MongoDB Compass

---

##  System Architecture

The application follows a client-server architecture with separate frontend, backend, and database layers.

Frontend – Flutter
- Responsive user interface.
- Provider-based state management.
- Repository-based data access.
- API communication with the backend.

Backend – Node.js & Express.js
- REST API endpoints.
- Business logic and validation.
- Authentication and authorization.
- Transaction and workflow management.

Database – MongoDB & Mongoose
- Structured document-based data storage.
- Mongoose schemas and models.
- Relationships between business entities.
- Branch-wise and customer-wise data management.

---

##  Key Business Workflows

The system incorporates business-specific workflows rather than treating every operation as an independent record.

- Sales workflow: Sales transactions generate invoices and associated order/delivery records.
- Customer ledger workflow: Credit sales and received payments update customer account balances.
- Inventory workflow: Stock movements are recorded through purchases, receipts, sales, returns, and transfers.
- Stock transfer workflow: The source branch initiates a transfer, and the receiving branch accepts it before destination stock is updated.
- Returns workflow: Sales returns are associated with their original transactions and reflected in customer outstanding balances.
- Multi-branch workflow: Branch inventory and daily books are maintained separately while customer accounts remain shared.

---

## Project Objectives

- Digitize traditional business operations.
- Centralize business information.
- Improve inventory tracking and visibility.
- Simplify sales, purchase, and invoice management.
- Maintain accurate customer ledgers.
- Support multi-branch business operations.
- Improve financial record management.
- Reduce dependency on disconnected manual processes.

## Development Experience

This project provided practical experience in:

- Client communication and requirement gathering.
- Real-world business process analysis.
- Full-stack application development.
- REST API development and integration.
- Database modelling and management.
- Authentication and authorization.
- Multi-branch business logic.
- Debugging, testing, and system integration.
- Technical documentation and research writing.

---

 Author

Patel Vansh Dineshbhai

Computer Engineering Student

Sankalchand Patel College of Engineering

---
