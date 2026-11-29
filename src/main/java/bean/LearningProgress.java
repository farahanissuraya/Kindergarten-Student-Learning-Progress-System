package bean;

import java.io.Serializable;

public class LearningProgress implements Serializable {
    private static final long serialVersionUID = 1L;

    private int progressID;
    private int studentID;
    private int teacherID;
    private String progressDate;

    // Domain 1: Reading
    private String readingTopic;
    private int readingRating;
    private String readingStatus;
    private String readingComment;

    // Domain 2: Writing
    private String writingTopic;
    private int writingRating;
    private String writingStatus;
    private String writingComment;

    // Domain 3: Counting
    private String countingTopic;
    private int countingRating;
    private String countingStatus;
    private String countingComment;

    // Rumusan & Cadangan
    private double progressPercentage;
    private String homeRecommendation;

    public LearningProgress() {
    }

    public int getProgressID() {
        return progressID;
    }

    public void setProgressID(int progressID) {
        this.progressID = progressID;
    }

    public int getStudentID() {
        return studentID;
    }

    public void setStudentID(int studentID) {
        this.studentID = studentID;
    }

    public int getTeacherID() {
        return teacherID;
    }

    public void setTeacherID(int teacherID) {
        this.teacherID = teacherID;
    }

    public String getProgressDate() {
        return progressDate;
    }

    public void setProgressDate(String progressDate) {
        this.progressDate = progressDate;
    }

    public String getReadingTopic() {
        return readingTopic;
    }

    public void setReadingTopic(String readingTopic) {
        this.readingTopic = readingTopic;
    }

    public int getReadingRating() {
        return readingRating;
    }

    public void setReadingRating(int readingRating) {
        this.readingRating = readingRating;
    }

    public String getReadingStatus() {
        return readingStatus;
    }

    public void setReadingStatus(String readingStatus) {
        this.readingStatus = readingStatus;
    }

    public String getReadingComment() {
        return readingComment;
    }

    public void setReadingComment(String readingComment) {
        this.readingComment = readingComment;
    }

    public String getWritingTopic() {
        return writingTopic;
    }

    public void setWritingTopic(String writingTopic) {
        this.writingTopic = writingTopic;
    }

    public int getWritingRating() {
        return writingRating;
    }

    public void setWritingRating(int writingRating) {
        this.writingRating = writingRating;
    }

    public String getWritingStatus() {
        return writingStatus;
    }

    public void setWritingStatus(String writingStatus) {
        this.writingStatus = writingStatus;
    }

    public String getWritingComment() {
        return writingComment;
    }

    public void setWritingComment(String writingComment) {
        this.writingComment = writingComment;
    }

    public String getCountingTopic() {
        return countingTopic;
    }

    public void setCountingTopic(String countingTopic) {
        this.countingTopic = countingTopic;
    }

    public int getCountingRating() {
        return countingRating;
    }

    public void setCountingRating(int countingRating) {
        this.countingRating = countingRating;
    }

    public String getCountingStatus() {
        return countingStatus;
    }

    public void setCountingStatus(String countingStatus) {
        this.countingStatus = countingStatus;
    }

    public String getCountingComment() {
        return countingComment;
    }

    public void setCountingComment(String countingComment) {
        this.countingComment = countingComment;
    }

    public double getProgressPercentage() {
        return progressPercentage;
    }

    public void setProgressPercentage(double progressPercentage) {
        this.progressPercentage = progressPercentage;
    }

    public String getHomeRecommendation() {
        return homeRecommendation;
    }

    public void setHomeRecommendation(String homeRecommendation) {
        this.homeRecommendation = homeRecommendation;
    }
}