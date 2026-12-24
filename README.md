# 🎓 Kindergarten Student Learning Progress System for Keedflix Centre

> A web-based management and progress tracking system designed for **Keedflix Centre** to streamline student enrollment, track learning progress, and facilitate parent-teacher interaction.

## 📑 Table of Contents

- [Project Overview](#project-overview)
- [Key Features](#key-features)
- [Tech Stack](#tech-stack)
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

<a id="database-schema"></a>

## 🗄️ Database Schema

The system runs on **Oracle Database** and consists of 9 tables:

| No. | Table | Description |
| --- | --- | --- |
| 1 | `Staff` | Parent entity for teachers and admins, storing staff IDs and roles |
| 2 | `Admin` | Staff members who manage teachers |
| 3 | `Teacher` | Teacher login credentials, contact information, and assigned admin |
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
