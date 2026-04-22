CREATE DATABASE university_db;

CREATE TABLE Students (
                          StudentID SERIAL PRIMARY KEY,
                          Name VARCHAR(100) NOT NULL
);

CREATE TABLE Courses (
                         CourseID SERIAL PRIMARY KEY,
                         Title VARCHAR(100) NOT NULL
);

CREATE TABLE Enrollments (
                             StudentID INT,
                             CourseID INT,
                             Grade INT,

                             PRIMARY KEY (StudentID, CourseID),

                             FOREIGN KEY (StudentID) REFERENCES Students(StudentID) ON DELETE CASCADE,
                             FOREIGN KEY (CourseID) REFERENCES Courses(CourseID) ON DELETE CASCADE
);

INSERT INTO Students (Name) VALUES
                                ('Ali'),
                                ('Aruzhan'),
                                ('Dias'),
                                ('Dana');

INSERT INTO Courses (Title) VALUES
                                ('Math'),
                                ('Physics'),
                                ('Databases');

INSERT INTO Enrollments (StudentID, CourseID, Grade) VALUES
                                                         (1, 1, 90),
                                                         (1, 2, 85),
                                                         (2, 1, 88),
                                                         (3, 3, 92);


-- 1
SELECT s.Name, COUNT(e.CourseID) AS course_count
FROM Students s
         LEFT JOIN Enrollments e ON s.StudentID = e.StudentID
GROUP BY s.StudentID;

--2
SELECT c.Title, AVG(e.Grade) AS avg_grade
FROM Courses c
         JOIN Enrollments e ON c.CourseID = e.CourseID
GROUP BY c.CourseID, c.Title
HAVING AVG(e.Grade) > 85;

--3
SELECT s.Name
FROM Students s
         LEFT JOIN Enrollments e ON s.StudentID = e.StudentID
WHERE e.StudentID IS NULL;