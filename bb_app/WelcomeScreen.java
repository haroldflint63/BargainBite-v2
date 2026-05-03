import javax.swing.*;
import javax.swing.border.*;
import java.awt.*;
import java.awt.event.*;
import java.awt.geom.*;

public class WelcomeScreen extends JFrame {
    private static final Color MD_PRIMARY = new Color(26, 115, 232);
    private static final Color MD_PRIMARY_DARK = new Color(23, 78, 166);
    private static final Color MD_BACKGROUND = new Color(248, 249, 250);
    private static final Color MD_SURFACE = new Color(255, 255, 255);
    private static final Color MD_TEXT_PRIMARY = new Color(32, 33, 36);
    private static final Color MD_TEXT_SECONDARY = new Color(95, 99, 104);
    
    private SettingsDialog settingsDialog;
    
    public WelcomeScreen() {
        settingsDialog = new SettingsDialog(this);
        initComponents();
    }
    
    private void initComponents() {
        setTitle("Smallville - Multi-Agent Simulation");
        setDefaultCloseOperation(WindowConstants.EXIT_ON_CLOSE);
        setSize(900, 650);
        setLocationRelativeTo(null);
        setLayout(new BorderLayout());
        getContentPane().setBackground(MD_BACKGROUND);
        
        JPanel mainPanel = new JPanel(new BorderLayout());
        mainPanel.setBackground(MD_BACKGROUND);
        mainPanel.setBorder(new EmptyBorder(40, 60, 40, 60));
        
        // Header
        JPanel headerPanel = createHeader();
        
        // Center content
        JPanel centerPanel = createCenterContent();
        
        // Footer
        JPanel footerPanel = createFooter();
        
        mainPanel.add(headerPanel, BorderLayout.NORTH);
        mainPanel.add(centerPanel, BorderLayout.CENTER);
        mainPanel.add(footerPanel, BorderLayout.SOUTH);
        
        add(mainPanel, BorderLayout.CENTER);
    }
    
    private JPanel createHeader() {
        JPanel header = new JPanel();
        header.setLayout(new BoxLayout(header, BoxLayout.Y_AXIS));
        header.setBackground(MD_BACKGROUND);
        header.setBorder(new EmptyBorder(0, 0, 30, 0));
        
        JLabel title = new JLabel("Smallville");
        title.setFont(new Font("Product Sans", Font.BOLD, 52));
        title.setForeground(MD_PRIMARY);
        title.setAlignmentX(Component.CENTER_ALIGNMENT);
        
        JLabel subtitle = new JLabel("Multi-Agent Generative Simulation");
        subtitle.setFont(new Font("Roboto", Font.PLAIN, 20));
        subtitle.setForeground(MD_TEXT_SECONDARY);
        subtitle.setAlignmentX(Component.CENTER_ALIGNMENT);
        
        JLabel location = new JLabel("Northridge, California");
        location.setFont(new Font("Roboto", Font.ITALIC, 16));
        location.setForeground(MD_TEXT_SECONDARY);
        location.setAlignmentX(Component.CENTER_ALIGNMENT);
        
        header.add(title);
        header.add(Box.createVerticalStrut(10));
        header.add(subtitle);
        header.add(Box.createVerticalStrut(8));
        header.add(location);
        
        return header;
    }
    
    private JPanel createCenterContent() {
        JPanel center = new JPanel();
        center.setLayout(new BoxLayout(center, BoxLayout.Y_AXIS));
        center.setBackground(MD_BACKGROUND);
        center.setBorder(new EmptyBorder(20, 0, 20, 0));
        
        // Info card
        JPanel infoCard = new JPanel();
        infoCard.setBackground(MD_SURFACE);
        infoCard.setLayout(new BoxLayout(infoCard, BoxLayout.Y_AXIS));
        infoCard.setBorder(BorderFactory.createCompoundBorder(
            new RoundedBorder(12, new Color(218, 220, 224)),
            new EmptyBorder(30, 40, 30, 40)
        ));
        infoCard.setMaximumSize(new Dimension(600, 280));
        
        String[] features = {
            "🏙️  Realistic city simulation based on Northridge, CA",
            "🤖  7 autonomous AI agents with unique personalities",
            "📍  10+ city locations including CSUN, malls, and parks",
            "💬  Dynamic social interactions and relationships",
            "📊  Real-time statistics and interaction analytics",
            "🗺️  Interactive city map with street grid visualization"
        };
        
        for (String feature : features) {
            JLabel featureLabel = new JLabel(feature);
            featureLabel.setFont(new Font("Roboto", Font.PLAIN, 15));
            featureLabel.setForeground(MD_TEXT_PRIMARY);
            featureLabel.setAlignmentX(Component.LEFT_ALIGNMENT);
            featureLabel.setBorder(new EmptyBorder(6, 0, 6, 0));
            infoCard.add(featureLabel);
        }
        
        center.add(infoCard);
        center.add(Box.createVerticalStrut(40));
        
        // Buttons panel
        JPanel buttonsPanel = new JPanel(new FlowLayout(FlowLayout.CENTER, 20, 0));
        buttonsPanel.setBackground(MD_BACKGROUND);
        buttonsPanel.setMaximumSize(new Dimension(700, 80));
        
        JButton startButton = createLargeButton("▶ Start Simulation", MD_PRIMARY, true);
        JButton settingsButton = createLargeButton("⚙ Settings", MD_TEXT_SECONDARY, false);
        JButton exitButton = createLargeButton("✕ Exit", new Color(217, 48, 37), false);
        
        startButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                startSimulation();
            }
        });
        
        settingsButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                settingsDialog.setVisible(true);
            }
        });
        
        exitButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                int choice = JOptionPane.showConfirmDialog(
                    WelcomeScreen.this,
                    "Are you sure you want to exit?",
                    "Exit Confirmation",
                    JOptionPane.YES_NO_OPTION,
                    JOptionPane.QUESTION_MESSAGE
                );
                if (choice == JOptionPane.YES_OPTION) {
                    System.exit(0);
                }
            }
        });
        
        buttonsPanel.add(startButton);
        buttonsPanel.add(settingsButton);
        buttonsPanel.add(exitButton);
        
        center.add(buttonsPanel);
        
        return center;
    }
    
    private JPanel createFooter() {
        JPanel footer = new JPanel(new FlowLayout(FlowLayout.CENTER));
        footer.setBackground(MD_BACKGROUND);
        footer.setBorder(new EmptyBorder(20, 0, 0, 0));
        
        JLabel copyright = new JLabel("© 2026 Smallville Simulation • Powered by Stanford Research");
        copyright.setFont(new Font("Roboto", Font.PLAIN, 12));
        copyright.setForeground(MD_TEXT_SECONDARY);
        
        footer.add(copyright);
        
        return footer;
    }
    
    private JButton createLargeButton(String text, Color color, boolean filled) {
        final JButton button = new JButton(text);
        button.setPreferredSize(new Dimension(200, 55));
        
        if (filled) {
            button.setBackground(color);
            button.setForeground(Color.WHITE);
        } else {
            button.setBackground(MD_SURFACE);
            button.setForeground(color);
            button.setBorder(BorderFactory.createCompoundBorder(
                new LineBorder(color, 2, true),
                new EmptyBorder(12, 24, 12, 24)
            ));
        }
        
        button.setFont(new Font("Roboto", Font.BOLD, 15));
        button.setFocusPainted(false);
        button.setCursor(new Cursor(Cursor.HAND_CURSOR));
        
        final Color finalColor = color;
        final boolean finalFilled = filled;
        
        button.addMouseListener(new MouseAdapter() {
            @Override
            public void mouseEntered(MouseEvent e) {
                if (finalFilled) {
                    button.setBackground(finalColor.brighter());
                } else {
                    button.setBackground(new Color(finalColor.getRed(), finalColor.getGreen(), 
                                                   finalColor.getBlue(), 20));
                }
            }
            
            @Override
            public void mouseExited(MouseEvent e) {
                if (finalFilled) {
                    button.setBackground(finalColor);
                } else {
                    button.setBackground(MD_SURFACE);
                }
            }
        });
        
        return button;
    }
    
    private void startSimulation() {
        // Close welcome screen
        dispose();
        
        // Launch main simulation UI
        SwingUtilities.invokeLater(new Runnable() {
            public void run() {
                SmallvilleUI ui = new SmallvilleUI();
                ui.setVisible(true);
            }
        });
    }
    
    private static class RoundedBorder extends AbstractBorder {
        private final int radius;
        private final Color color;
        
        RoundedBorder(int radius, Color color) {
            this.radius = radius;
            this.color = color;
        }
        
        @Override
        public void paintBorder(Component c, Graphics g, int x, int y, int width, int height) {
            Graphics2D g2 = (Graphics2D) g.create();
            g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
            
            // Shadow
            g2.setColor(new Color(0, 0, 0, 15));
            g2.fillRoundRect(x + 2, y + 2, width - 4, height - 4, radius, radius);
            
            // Border
            g2.setColor(color);
            g2.setStroke(new BasicStroke(1.5f));
            g2.drawRoundRect(x, y, width - 1, height - 1, radius, radius);
            
            g2.dispose();
        }
        
        @Override
        public Insets getBorderInsets(Component c) {
            return new Insets(4, 4, 4, 4);
        }
    }
}
