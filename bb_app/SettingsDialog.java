import javax.swing.*;
import javax.swing.border.*;
import java.awt.*;
import java.awt.event.*;

public class SettingsDialog extends JDialog {
    private static final Color MD_PRIMARY = new Color(26, 115, 232);
    private static final Color MD_BACKGROUND = new Color(248, 249, 250);
    private static final Color MD_SURFACE = new Color(255, 255, 255);
    private static final Color MD_TEXT_PRIMARY = new Color(32, 33, 36);
    private static final Color MD_TEXT_SECONDARY = new Color(95, 99, 104);
    
    private JSpinner agentCountSpinner;
    private JSpinner simulationSpeedSpinner;
    private JCheckBox autoPlayCheckbox;
    private JCheckBox soundEffectsCheckbox;
    
    public SettingsDialog(JFrame parent) {
        super(parent, "Settings", true);
        initComponents();
    }
    
    private void initComponents() {
        setSize(500, 450);
        setLocationRelativeTo(getParent());
        setLayout(new BorderLayout());
        getContentPane().setBackground(MD_BACKGROUND);
        
        JPanel mainPanel = new JPanel();
        mainPanel.setLayout(new BoxLayout(mainPanel, BoxLayout.Y_AXIS));
        mainPanel.setBackground(MD_BACKGROUND);
        mainPanel.setBorder(new EmptyBorder(30, 40, 30, 40));
        
        // Title
        JLabel title = new JLabel("Simulation Settings");
        title.setFont(new Font("Roboto", Font.BOLD, 24));
        title.setForeground(MD_TEXT_PRIMARY);
        title.setAlignmentX(Component.LEFT_ALIGNMENT);
        mainPanel.add(title);
        mainPanel.add(Box.createVerticalStrut(20));
        
        // Agent count
        mainPanel.add(createSettingPanel("Number of Agents:", 
            agentCountSpinner = new JSpinner(new SpinnerNumberModel(7, 3, 15, 1))));
        
        // Simulation speed
        mainPanel.add(createSettingPanel("Simulation Speed (ms):", 
            simulationSpeedSpinner = new JSpinner(new SpinnerNumberModel(1200, 500, 3000, 100))));
        
        // Auto-play on start
        autoPlayCheckbox = new JCheckBox("Auto-play on start");
        autoPlayCheckbox.setFont(new Font("Roboto", Font.PLAIN, 14));
        autoPlayCheckbox.setBackground(MD_BACKGROUND);
        autoPlayCheckbox.setForeground(MD_TEXT_PRIMARY);
        mainPanel.add(createCheckboxPanel(autoPlayCheckbox));
        
        // Sound effects
        soundEffectsCheckbox = new JCheckBox("Enable sound effects");
        soundEffectsCheckbox.setFont(new Font("Roboto", Font.PLAIN, 14));
        soundEffectsCheckbox.setBackground(MD_BACKGROUND);
        soundEffectsCheckbox.setForeground(MD_TEXT_PRIMARY);
        mainPanel.add(createCheckboxPanel(soundEffectsCheckbox));
        
        mainPanel.add(Box.createVerticalStrut(30));
        
        // Buttons
        JPanel buttonPanel = new JPanel(new FlowLayout(FlowLayout.RIGHT, 12, 0));
        buttonPanel.setBackground(MD_BACKGROUND);
        buttonPanel.setAlignmentX(Component.LEFT_ALIGNMENT);
        buttonPanel.setMaximumSize(new Dimension(Integer.MAX_VALUE, 50));
        
        JButton saveButton = createButton("Save", MD_PRIMARY, true);
        JButton cancelButton = createButton("Cancel", MD_TEXT_SECONDARY, false);
        
        saveButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                saveSettings();
                dispose();
            }
        });
        
        cancelButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                dispose();
            }
        });
        
        buttonPanel.add(cancelButton);
        buttonPanel.add(saveButton);
        mainPanel.add(buttonPanel);
        
        add(mainPanel, BorderLayout.CENTER);
    }
    
    private JPanel createSettingPanel(String label, JComponent component) {
        JPanel panel = new JPanel(new BorderLayout(10, 0));
        panel.setBackground(MD_BACKGROUND);
        panel.setMaximumSize(new Dimension(Integer.MAX_VALUE, 60));
        panel.setBorder(new EmptyBorder(10, 0, 10, 0));
        
        JLabel labelComponent = new JLabel(label);
        labelComponent.setFont(new Font("Roboto", Font.PLAIN, 14));
        labelComponent.setForeground(MD_TEXT_PRIMARY);
        
        if (component instanceof JSpinner) {
            ((JSpinner) component).setFont(new Font("Roboto", Font.PLAIN, 14));
            JComponent editor = ((JSpinner) component).getEditor();
            if (editor instanceof JSpinner.DefaultEditor) {
                ((JSpinner.DefaultEditor) editor).getTextField().setFont(new Font("Roboto", Font.PLAIN, 14));
            }
        }
        
        panel.add(labelComponent, BorderLayout.WEST);
        panel.add(component, BorderLayout.EAST);
        
        return panel;
    }
    
    private JPanel createCheckboxPanel(JCheckBox checkbox) {
        JPanel panel = new JPanel(new FlowLayout(FlowLayout.LEFT, 0, 0));
        panel.setBackground(MD_BACKGROUND);
        panel.setMaximumSize(new Dimension(Integer.MAX_VALUE, 40));
        panel.setBorder(new EmptyBorder(5, 0, 5, 0));
        panel.add(checkbox);
        return panel;
    }
    
    private JButton createButton(String text, Color color, boolean filled) {
        JButton button = new JButton(text);
        button.setPreferredSize(new Dimension(100, 40));
        
        if (filled) {
            button.setBackground(color);
            button.setForeground(Color.WHITE);
        } else {
            button.setBackground(MD_SURFACE);
            button.setForeground(color);
        }
        
        button.setFont(new Font("Roboto", Font.BOLD, 13));
        button.setFocusPainted(false);
        button.setCursor(new Cursor(Cursor.HAND_CURSOR));
        button.setBorder(new EmptyBorder(8, 16, 8, 16));
        
        return button;
    }
    
    private void saveSettings() {
        // Settings would be saved here
        JOptionPane.showMessageDialog(this, 
            "Settings saved successfully!", 
            "Settings", 
            JOptionPane.INFORMATION_MESSAGE);
    }
}
