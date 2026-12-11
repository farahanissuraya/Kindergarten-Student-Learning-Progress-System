package bean;

import java.io.Serializable;

public class Class implements Serializable {
    private static final long serialVersionUID = 1L;

    private int classID;
    private String className;
    private int academicYear;
    private int teacherID;
    private String ageLabel;
    private int studentCount;

    public Class() {}

    public int getClassID() { return classID; }
    public void setClassID(int classID) { this.classID = classID; }

    public String getClassName() { return className; }
    public void setClassName(String className) { this.className = className; }

    public int getAcademicYear() { return academicYear; }
    public void setAcademicYear(int academicYear) { this.academicYear = academicYear; }

    public int getTeacherID() { return teacherID; }
    public void setTeacherID(int teacherID) { this.teacherID = teacherID; }

    public String getAgeLabel() { return ageLabel; }
    public void setAgeLabel(String ageLabel) { this.ageLabel = ageLabel; }

    public int getStudentCount() { return studentCount; }
    public void setStudentCount(int studentCount) { this.studentCount = studentCount; }
}