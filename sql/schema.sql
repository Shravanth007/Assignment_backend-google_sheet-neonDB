DROP TABLE IF EXISTS enrollments CASCADE;
DROP TABLE IF EXISTS courses CASCADE;
DROP TABLE IF EXISTS students CASCADE;
DROP TABLE IF EXISTS departments CASCADE;
CREATE TABLE departments (
    department_id SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    department_code VARCHAR(50) NOT NULL UNIQUE,
    head_of_department VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_dept_code_format CHECK (department_code ~ '^[A-Z0-9&\s]{2,50}$')
);
CREATE TABLE students (
    student_id SERIAL PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    phone VARCHAR(20),
    date_of_birth DATE,
    enrollment_date DATE DEFAULT CURRENT_DATE,
    department_id INTEGER,
    current_year INTEGER CHECK (current_year BETWEEN 1 AND 4),
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'inactive', 'graduated', 'suspended')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_student_department FOREIGN KEY (department_id) 
        REFERENCES departments(department_id) ON DELETE SET NULL,
    CONSTRAINT chk_email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$')
);
CREATE TABLE courses (
    course_id SERIAL PRIMARY KEY,
    course_code VARCHAR(20) NOT NULL UNIQUE,
    course_name VARCHAR(200) NOT NULL,
    department_id INTEGER NOT NULL,
    credits INTEGER CHECK (credits BETWEEN 1 AND 6),
    semester INTEGER CHECK (semester BETWEEN 1 AND 8),
    max_enrollment INTEGER DEFAULT 60,
    description TEXT,
    prerequisites TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_course_department FOREIGN KEY (department_id) 
        REFERENCES departments(department_id) ON DELETE CASCADE
);
CREATE TABLE enrollments (
    enrollment_id SERIAL PRIMARY KEY,
    student_id INTEGER NOT NULL,
    course_id INTEGER NOT NULL,
    enrollment_date DATE DEFAULT CURRENT_DATE,
    grade VARCHAR(5),
    grade_points DECIMAL(3,2),
    attendance_percentage DECIMAL(5,2) CHECK (attendance_percentage BETWEEN 0 AND 100),
    status VARCHAR(20) DEFAULT 'enrolled' CHECK (status IN ('enrolled', 'completed', 'dropped', 'failed')),
    remarks TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_enrollment_student FOREIGN KEY (student_id) 
        REFERENCES students(student_id) ON DELETE CASCADE,
    CONSTRAINT fk_enrollment_course FOREIGN KEY (course_id) 
        REFERENCES courses(course_id) ON DELETE CASCADE,
    CONSTRAINT chk_grade_format CHECK (grade IN ('A+', 'A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'C-', 'D', 'F', 'I', 'W', NULL)),
    CONSTRAINT chk_grade_points_range CHECK (grade_points BETWEEN 0 AND 4.0),
    CONSTRAINT uq_student_course UNIQUE (student_id, course_id)
);
CREATE INDEX idx_dept_name ON departments(department_name);
CREATE INDEX idx_dept_code ON departments(department_code);
CREATE INDEX idx_student_email ON students(email);
CREATE INDEX idx_student_department ON students(department_id);
CREATE INDEX idx_student_name ON students(student_name);
CREATE INDEX idx_student_year ON students(current_year);
CREATE INDEX idx_student_status ON students(status);
CREATE INDEX idx_course_code ON courses(course_code);
CREATE INDEX idx_course_department ON courses(department_id);
CREATE INDEX idx_course_name ON courses(course_name);
CREATE INDEX idx_course_semester ON courses(semester);
CREATE INDEX idx_enrollment_student ON enrollments(student_id);
CREATE INDEX idx_enrollment_course ON enrollments(course_id);
CREATE INDEX idx_enrollment_grade ON enrollments(grade);
CREATE INDEX idx_enrollment_status ON enrollments(status);
CREATE INDEX idx_enrollment_date ON enrollments(enrollment_date);
CREATE INDEX idx_student_dept_year ON students(department_id, current_year);
CREATE INDEX idx_enrollment_student_status ON enrollments(student_id, status);
CREATE INDEX idx_course_dept_semester ON courses(department_id, semester);
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER update_departments_updated_at
    BEFORE UPDATE ON departments
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_students_updated_at
    BEFORE UPDATE ON students
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_courses_updated_at
    BEFORE UPDATE ON courses
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_enrollments_updated_at
    BEFORE UPDATE ON enrollments
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE FUNCTION calculate_student_gpa(p_student_id INTEGER)
RETURNS DECIMAL(3,2) AS $$
DECLARE
    v_gpa DECIMAL(3,2);
BEGIN
    SELECT ROUND(AVG(grade_points)::numeric, 2)
    INTO v_gpa
    FROM enrollments
    WHERE student_id = p_student_id
      AND status = 'completed'
      AND grade_points IS NOT NULL;
    RETURN COALESCE(v_gpa, 0.00);
END;
$$ LANGUAGE plpgsql;
COMMENT ON TABLE departments IS 'Academic departments within the institution';
COMMENT ON TABLE students IS 'Student information and enrollment details';
COMMENT ON TABLE courses IS 'Course catalog with department associations';
COMMENT ON TABLE enrollments IS 'Student course enrollments and academic performance';
COMMENT ON COLUMN students.status IS 'Student status: active, inactive, graduated, suspended';
COMMENT ON COLUMN courses.credits IS 'Credit hours for the course (1-6)';
COMMENT ON COLUMN enrollments.grade_points IS 'Grade points on 4.0 scale';
COMMENT ON COLUMN enrollments.status IS 'Enrollment status: enrolled, completed, dropped, failed';
DO $$
BEGIN
    RAISE NOTICE '✅ Schema created successfully!';
    RAISE NOTICE '📊 Tables: departments, students, courses, enrollments';
    RAISE NOTICE '🔍 Indexes created for optimal query performance';
    RAISE NOTICE '🔧 Triggers configured for automatic timestamp updates';
END $$;