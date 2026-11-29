package bean;

public class Admin extends Staff {
    private static final long serialVersionUID = 1L;

    private int adminID;

    public Admin() {
    }

    public int getAdminID() {
        return adminID;
    }

    public void setAdminID(int adminID) {
        this.adminID = adminID;
    }
}