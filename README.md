# 🎓 Kindergarten Student Learning Progress System for Keedflix Centre

> A web-based management and progress tracking system designed for **Keedflix Centre** to streamline student enrollment, track learning progress, and facilitate parent-teacher interaction.

## 📑 Table of Contents

- [Project Overview](#project-overview)
- [Key Features](#key-features)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Database Schema](#database-schema)
- [Author](#author)

<a id="project-overview"></a>

## 📌 Project Overview

The **Kindergarten Student Learning Progress System** is built to solve the inefficiencies of manual student record-keeping and progress reporting at Keedflix Centre. By digitizing student profiles, class management, and learning achievements in reading, writing, and counting, the system gives teachers and administrators real-time insights while keeping parents informed.

<a id="key-features"></a>

## ✨ Key Features

- **Centralized Dashboard**: High-level overview of student enrollment metrics, average class progress, and activity logs.
- **Student and Parent Enrollment**: Multi-step registration portal that links parent credentials to student profiles.
- **Student Directory**: Quick search, filtering by class, and printable student rosters.
- **Learning Progress Tracking**: Topics, ratings, statuses, and teacher comments for reading, writing, and counting, with progress percentages and recommendations for learning at home.
- **Parent-Teacher Chat**: Direct messaging between parents and teachers, with read status for each message.
- **News and Announcements**: News posts with categories, attachments, target audiences, and pinning for important updates.
- **User Profile Management**: Self-service profile updates with role-based access for admins, teachers, and parents.

<a id="tech-stack"></a>

## 🛠️ Tech Stack

| Layer | Technology |
| --- | --- |
| Backend | Java Servlets, JSP (JavaServer Pages) |
| Database | Oracle Database |
| Frontend | HTML5, CSS3 (*neobrutalism UI style*), JavaScript |
| Web Server | Apache Tomcat |
| IDE and Tools | Eclipse IDE, Git |

<a id="getting-started"></a>

## 🚀 Getting Started

### Prerequisites

- Java Development Kit (JDK)
- Eclipse IDE with Java web development tools
- Apache Tomcat
- Oracle Database 18c or later
- Oracle SQL Developer or SQL*Plus
- Oracle JDBC driver

### 1. Set up the database

Connect to Oracle as an administrator and create a user for the system:

```sql
CREATE USER keedflix IDENTIFIED BY your_password;
GRANT CONNECT, RESOURCE TO keedflix;
ALTER USER keedflix QUOTA UNLIMITED ON USERS;
```

Then connect as the new user and run `keedflix_kindergarten_sample.sql`. In SQL Developer, open the file and press **F5** (Run Script). In SQL*Plus, run:

```sql
@keedflix_kindergarten_sample.sql
```

The script creates all tables, sample data, and constraints.

> **Note:** Oracle may report `ORA-01442` for `ADMINID` and `STAFFID`. These identity columns are already `NOT NULL`, so the message can be ignored.

### 2. Configure the project

1. Clone or download this repository and import it into Eclipse.
2. Make sure the Oracle JDBC driver is available to the project.
3. Update the database connection settings with your Oracle host, port, service name, username, and password.

### 3. Run the system

1. Add Apache Tomcat as a server in Eclipse.
2. Right-click the project and select **Run As > Run on Server**.

### 4. Log in with a sample account

| Role | Email | Password |
| --- | --- | --- |
| Admin | `principal.ward@keedflix.edu` | `admin123` |
| Teacher | `clara.davis@keedflix.edu` | `teacher123` |
| Parent | `ibubapa18@contoh.keedflix.my` | `keedflix123` |

> **Note:** These accounts are for local testing only. Change or remove them before hosting the system online.

<a id="database-schema"></a>

## 🗄️ Database Schema

The system runs on **Oracle Database** and consists of 9 tables:

| No. | Table | Description |
| --- | --- | --- |
| 1 | `Staff` | Parent entity for teachers and admins, storing staff IDs and roles |
| 2 | `Admin` | Staff members who manage teachers |
| 3 | `Teacher` | Login credentials and contact information for teachers and the admin, plus each teacher's assigned admin |
| 4 | `Parent` | Parent login credentials, contact details, and personal profiles |
| 5 | `Student` | Student profiles, ages, class assignments, and parent links |
| 6 | `Class` | Class names, academic years, and assigned teachers |
| 7 | `LearningProgress` | Topics, ratings, statuses, and comments for reading, writing, and counting, plus progress percentages and home recommendations |
| 8 | `Chat` | Messages between parents and teachers, including sent time and read status |
| 9 | `News` | News posts with categories, attachments, target audiences, and pinned status |

<a id="author"></a>

## 👤 Author

**Farahanis Suraya Binti Ahmad Kamal**

- Student ID: 2025159901
- Final-year Information Systems Engineering student at UiTM Jasin, Melaka, Malaysia
