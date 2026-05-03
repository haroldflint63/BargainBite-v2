import javax.swing.*;
import javax.swing.border.*;
import java.awt.*;
import java.awt.event.*;
import java.awt.geom.*;
import java.util.List;
import java.util.*;

public class SmallvilleUI extends JFrame {
    private final SmallvilleSimulation simulation;
    private final DefaultListModel<String> agentListModel;
    private final DefaultListModel<String> locationListModel;
    private final JTextArea eventLogArea;
    private final WorldMapPanel worldMapPanel;
    private final StatsPanel statsPanel;
    private final InteractionTimelinePanel timelinePanel;
    private final JLabel dayLabel;
    private final JLabel statsLabel;
    private final JButton simulateButton;
    private final JButton autoPlayButton;
    private final JButton pauseButton;
    private final JButton resetButton;
    private final JSlider speedSlider;
    private final javax.swing.Timer autoPlayTimer;
    private final List<InteractionEvent> interactionHistory;
    
    // Material Design Colors
    private static final Color MD_PRIMARY = new Color(26, 115, 232);
    private static final Color MD_PRIMARY_DARK = new Color(23, 78, 166);
    private static final Color MD_ACCENT = new Color(251, 188, 4);
    private static final Color MD_BACKGROUND = new Color(248, 249, 250);
    private static final Color MD_SURFACE = new Color(255, 255, 255);
    private static final Color MD_ERROR = new Color(217, 48, 37);
    private static final Color MD_TEXT_PRIMARY = new Color(32, 33, 36);
    private static final Color MD_TEXT_SECONDARY = new Color(95, 99, 104);
    private static final Color MD_DIVIDER = new Color(218, 220, 224);

    public SmallvilleUI() {
        simulation = new SmallvilleSimulation();
        agentListModel = new DefaultListModel<>();
        locationListModel = new DefaultListModel<>();
        eventLogArea = new JTextArea();
        worldMapPanel = new WorldMapPanel();
        statsPanel = new StatsPanel();
        timelinePanel = new InteractionTimelinePanel();
        dayLabel = new JLabel("Day 1");
        statsLabel = new JLabel("Interactions: 0");
        simulateButton = new JButton("▶ Simulate Day");
        autoPlayButton = new JButton("🔄 Auto Play");
        pauseButton = new JButton("⏸ Pause");
        resetButton = new JButton("↻ Reset");
        speedSlider = new JSlider(JSlider.HORIZONTAL, 500, 3000, 1200);
        interactionHistory = new ArrayList<>();

        autoPlayTimer = new javax.swing.Timer(1200, new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                runDay();
            }
        });
        autoPlayTimer.setRepeats(true);
        
        speedSlider.addChangeListener(new javax.swing.event.ChangeListener() {
            public void stateChanged(javax.swing.event.ChangeEvent e) {
                autoPlayTimer.setDelay(speedSlider.getValue());
            }
        });

        configureLookAndFeel();
        buildLayout();
        bindActions();
        refreshPanels();
    }

    public static void launch() {
        SwingUtilities.invokeLater(new Runnable() {
            public void run() {
                WelcomeScreen welcome = new WelcomeScreen();
                welcome.setVisible(true);
            }
        });
    }

    private void configureLookAndFeel() {
        try {
            UIManager.setLookAndFeel("javax.swing.plaf.nimbus.NimbusLookAndFeel");
        } catch (Exception ignored) {
            // Fallback to default look and feel
        }
    }

    private void buildLayout() {
        setTitle("Smallville — Generative Agents Simulation");
        setDefaultCloseOperation(WindowConstants.EXIT_ON_CLOSE);
        setSize(1600, 940);
        setLocationRelativeTo(null);
        setLayout(new BorderLayout(0, 0));
        getContentPane().setBackground(MD_BACKGROUND);

        JPanel header = createHeader();
        JPanel mainContent = createMainContent();
        JPanel footer = createFooter();

        add(header, BorderLayout.NORTH);
        add(mainContent, BorderLayout.CENTER);
        add(footer, BorderLayout.SOUTH);
    }
    
    private JPanel createMainContent() {
        JPanel main = new JPanel(new BorderLayout(0, 0));
        main.setBackground(MD_BACKGROUND);
        main.setBorder(new EmptyBorder(0, 16, 16, 16));
        
        JPanel center = createCenterPanel();
        JPanel sidebarLeft = createAgentPanel();
        JPanel sidebarRight = createStatsPanel();
        
        JSplitPane leftSplit = new JSplitPane(JSplitPane.HORIZONTAL_SPLIT, sidebarLeft, center);
        leftSplit.setResizeWeight(0.18);
        leftSplit.setBorder(null);
        leftSplit.setDividerSize(1);
        leftSplit.setDividerLocation(280);
        
        JSplitPane mainSplit = new JSplitPane(JSplitPane.HORIZONTAL_SPLIT, leftSplit, sidebarRight);
        mainSplit.setResizeWeight(0.75);
        mainSplit.setBorder(null);
        mainSplit.setDividerSize(1);
        
        main.add(mainSplit, BorderLayout.CENTER);
        return main;
    }

    private JPanel createHeader() {
        JPanel header = new JPanel(new BorderLayout());
        header.setBorder(new EmptyBorder(20, 24, 20, 24));
        header.setBackground(MD_SURFACE);
        header.setBorder(BorderFactory.createCompoundBorder(
            BorderFactory.createMatteBorder(0, 0, 1, 0, MD_DIVIDER),
            new EmptyBorder(20, 24, 20, 24)
        ));

        JLabel title = new JLabel("Smallville");
        title.setForeground(MD_TEXT_PRIMARY);
        title.setFont(new Font("Product Sans", Font.BOLD, 28));

        JLabel subtitle = new JLabel("Multi-Agent Simulation Platform");
        subtitle.setForeground(MD_TEXT_SECONDARY);
        subtitle.setFont(new Font("Roboto", Font.PLAIN, 14));

        JPanel titleStack = new JPanel();
        titleStack.setLayout(new BoxLayout(titleStack, BoxLayout.Y_AXIS));
        titleStack.setBackground(MD_SURFACE);
        titleStack.add(title);
        titleStack.add(Box.createVerticalStrut(4));
        titleStack.add(subtitle);

        JPanel statusPanel = new JPanel(new FlowLayout(FlowLayout.RIGHT, 16, 0));
        statusPanel.setBackground(MD_SURFACE);
        
        dayLabel.setForeground(MD_TEXT_PRIMARY);
        dayLabel.setFont(new Font("Roboto", Font.BOLD, 15));
        
        statsLabel.setForeground(MD_TEXT_SECONDARY);
        statsLabel.setFont(new Font("Roboto", Font.PLAIN, 14));
        
        JPanel dayChip = createChip("📅", dayLabel, MD_PRIMARY);
        JPanel statsChip = createChip("💬", statsLabel, MD_ACCENT);
        
        statusPanel.add(statsChip);
        statusPanel.add(dayChip);

        header.add(titleStack, BorderLayout.WEST);
        header.add(statusPanel, BorderLayout.EAST);
        return header;
    }
    
    private JPanel createChip(String icon, JLabel label, Color accentColor) {
        JPanel chip = new JPanel(new FlowLayout(FlowLayout.LEFT, 8, 6));
        chip.setBackground(new Color(accentColor.getRed(), accentColor.getGreen(), accentColor.getBlue(), 20));
        chip.setBorder(BorderFactory.createCompoundBorder(
            new LineBorder(new Color(accentColor.getRed(), accentColor.getGreen(), accentColor.getBlue(), 40), 1, true),
            new EmptyBorder(2, 8, 2, 8)
        ));
        
        JLabel iconLabel = new JLabel(icon);
        iconLabel.setFont(new Font("Segoe UI Emoji", Font.PLAIN, 14));
        chip.add(iconLabel);
        chip.add(label);
        return chip;
    }

    private JPanel createCenterPanel() {
        JPanel center = new JPanel(new BorderLayout(0, 12));
        center.setBackground(MD_BACKGROUND);

        JPanel topSection = new JPanel(new BorderLayout(12, 0));
        topSection.setBackground(MD_BACKGROUND);
        
        JPanel narrativePanel = createElevatedPanel("Daily Narrative");
        narrativePanel.setLayout(new BorderLayout());

        eventLogArea.setEditable(false);
        eventLogArea.setFont(new Font("Roboto Mono", Font.PLAIN, 13));
        eventLogArea.setLineWrap(true);
        eventLogArea.setWrapStyleWord(true);
        eventLogArea.setBackground(MD_SURFACE);
        eventLogArea.setForeground(MD_TEXT_PRIMARY);
        eventLogArea.setBorder(new EmptyBorder(12, 12, 12, 12));

        JScrollPane scroll = new JScrollPane(eventLogArea);
        scroll.setBorder(null);
        scroll.getViewport().setBackground(MD_SURFACE);
        narrativePanel.add(scroll, BorderLayout.CENTER);

        JPanel mapPanel = createElevatedPanel("Live Town Map");
        mapPanel.setLayout(new BorderLayout());
        mapPanel.add(worldMapPanel, BorderLayout.CENTER);

        JSplitPane topSplit = new JSplitPane(JSplitPane.HORIZONTAL_SPLIT, narrativePanel, mapPanel);
        topSplit.setResizeWeight(0.50);
        topSplit.setBorder(null);
        topSplit.setDividerSize(12);
        topSection.add(topSplit, BorderLayout.CENTER);
        
        JPanel timelineWrapper = createElevatedPanel("Interaction Timeline");
        timelineWrapper.setLayout(new BorderLayout());
        timelineWrapper.add(timelinePanel, BorderLayout.CENTER);
        timelineWrapper.setPreferredSize(new Dimension(0, 180));

        center.add(topSection, BorderLayout.CENTER);
        center.add(timelineWrapper, BorderLayout.SOUTH);
        return center;
    }
    
    private JPanel createElevatedPanel(String title) {
        JPanel panel = new JPanel();
        panel.setBackground(MD_SURFACE);
        panel.setBorder(BorderFactory.createCompoundBorder(
            new ShadowBorder(),
            new EmptyBorder(16, 16, 16, 16)
        ));
        
        JLabel titleLabel = new JLabel(title);
        titleLabel.setFont(new Font("Roboto", Font.BOLD, 14));
        titleLabel.setForeground(MD_TEXT_PRIMARY);
        titleLabel.setBorder(new EmptyBorder(0, 0, 12, 0));
        
        panel.setLayout(new BorderLayout());
        panel.add(titleLabel, BorderLayout.NORTH);
        
        return panel;
    }

    private JPanel createAgentPanel() {
        JList<String> agentList = new JList<>(agentListModel);
        agentList.setFont(new Font("Roboto", Font.PLAIN, 13));
        agentList.setFixedCellHeight(48);
        agentList.setBackground(MD_SURFACE);
        agentList.setForeground(MD_TEXT_PRIMARY);
        agentList.setSelectionBackground(new Color(MD_PRIMARY.getRed(), MD_PRIMARY.getGreen(), MD_PRIMARY.getBlue(), 30));
        agentList.setSelectionForeground(MD_PRIMARY);
        agentList.setBorder(new EmptyBorder(8, 8, 8, 8));
        agentList.setCellRenderer(new AgentCellRenderer());

        JScrollPane scroll = new JScrollPane(agentList);
        scroll.setBorder(null);
        scroll.getViewport().setBackground(MD_SURFACE);

        JPanel panel = createElevatedPanel("Agents");
        panel.setPreferredSize(new Dimension(280, 0));
        panel.add(scroll, BorderLayout.CENTER);
        return panel;
    }

    private JPanel createStatsPanel() {
        JPanel panel = createElevatedPanel("Statistics & Insights");
        panel.setPreferredSize(new Dimension(320, 0));
        
        JPanel content = new JPanel();
        content.setLayout(new BoxLayout(content, BoxLayout.Y_AXIS));
        content.setBackground(MD_SURFACE);
        content.add(statsPanel);
        
        panel.add(content, BorderLayout.CENTER);
        return panel;
    }

    private JPanel createFooter() {
        JPanel footer = new JPanel(new BorderLayout());
        footer.setBorder(BorderFactory.createCompoundBorder(
            BorderFactory.createMatteBorder(1, 0, 0, 0, MD_DIVIDER),
            new EmptyBorder(16, 24, 16, 24)
        ));
        footer.setBackground(MD_SURFACE);
        
        JPanel speedControl = new JPanel(new FlowLayout(FlowLayout.LEFT, 12, 0));
        speedControl.setBackground(MD_SURFACE);
        JLabel speedLabel = new JLabel("Speed:");
        speedLabel.setFont(new Font("Roboto", Font.PLAIN, 13));
        speedLabel.setForeground(MD_TEXT_SECONDARY);
        speedSlider.setBackground(MD_SURFACE);
        speedSlider.setPreferredSize(new Dimension(150, 28));
        speedControl.add(speedLabel);
        speedControl.add(speedSlider);

        JPanel controls = new JPanel(new FlowLayout(FlowLayout.RIGHT, 12, 0));
        controls.setBackground(MD_SURFACE);

        styleMaterialButton(simulateButton, MD_PRIMARY, true);
        styleMaterialButton(autoPlayButton, MD_PRIMARY, false);
        styleMaterialButton(pauseButton, MD_TEXT_SECONDARY, false);
        styleMaterialButton(resetButton, MD_ERROR, false);

        controls.add(resetButton);
        controls.add(pauseButton);
        controls.add(autoPlayButton);
        controls.add(simulateButton);
        
        footer.add(speedControl, BorderLayout.WEST);
        footer.add(controls, BorderLayout.EAST);
        return footer;
    }

    private void styleMaterialButton(JButton button, Color color, boolean raised) {
        final JButton finalButton = button;
        final Color finalColor = color;
        final boolean finalRaised = raised;
        
        if (finalRaised) {
            finalButton.setBackground(finalColor);
            finalButton.setForeground(Color.WHITE);
        } else {
            finalButton.setBackground(MD_SURFACE);
            finalButton.setForeground(finalColor);
        }
        finalButton.setFocusPainted(false);
        finalButton.setFont(new Font("Roboto", Font.BOLD, 13));
        finalButton.setBorder(new EmptyBorder(10, 20, 10, 20));
        finalButton.setCursor(new Cursor(Cursor.HAND_CURSOR));
        
        finalButton.addMouseListener(new MouseAdapter() {
            @Override
            public void mouseEntered(MouseEvent e) {
                if (finalRaised) {
                    finalButton.setBackground(finalColor.brighter());
                } else {
                    finalButton.setBackground(new Color(finalColor.getRed(), finalColor.getGreen(), finalColor.getBlue(), 20));
                }
            }
            
            @Override
            public void mouseExited(MouseEvent e) {
                if (finalRaised) {
                    finalButton.setBackground(finalColor);
                } else {
                    finalButton.setBackground(MD_SURFACE);
                }
            }
        });
    }

    private void bindActions() {
        simulateButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                runDay();
            }
        });
        autoPlayButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                autoPlayTimer.start();
                autoPlayButton.setEnabled(false);
                pauseButton.setEnabled(true);
            }
        });
        pauseButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                autoPlayTimer.stop();
                autoPlayButton.setEnabled(true);
                pauseButton.setEnabled(false);
            }
        });
        resetButton.addActionListener(new ActionListener() {
            public void actionPerformed(ActionEvent e) {
                resetSimulation();
            }
        });

        pauseButton.setEnabled(false);
    }

    private void runDay() {
        simulation.simulateDay();
        List<String> events = simulation.getEventLogSnapshot();
        appendLog(events);
        extractInteractions(events);
        refreshPanels();
    }
    
    private void extractInteractions(List<String> events) {
        for (String event : events) {
            if (event.contains(" -> ")) {
                interactionHistory.add(new InteractionEvent(
                    simulation.getCurrentDay(),
                    event,
                    System.currentTimeMillis()
                ));
            }
        }
        if (interactionHistory.size() > 100) {
            interactionHistory.subList(0, interactionHistory.size() - 100).clear();
        }
    }

    private void resetSimulation() {
        autoPlayTimer.stop();
        eventLogArea.setText("");
        autoPlayButton.setEnabled(true);
        pauseButton.setEnabled(false);
        interactionHistory.clear();

        simulation.reset();
        appendLog(simulation.getEventLogSnapshot());
        refreshPanels();
    }

    private void refreshPanels() {
        dayLabel.setText("Day " + simulation.getCurrentDay());
        
        long todayInteractions = 0;
        for (InteractionEvent event : interactionHistory) {
            if (event.day == simulation.getCurrentDay()) {
                todayInteractions++;
            }
        }
        statsLabel.setText("Interactions: " + todayInteractions);

        agentListModel.clear();
        for (Agent agent : simulation.getAgents()) {
            agentListModel.addElement(agent.toString());
        }

        locationListModel.clear();
        for (Location location : simulation.getLocations()) {
            locationListModel.addElement(location.toString());
        }

        worldMapPanel.repaint();
        statsPanel.updateStats();
        timelinePanel.repaint();
    }

    private void appendLog(List<String> entries) {
        for (String entry : entries) {
            eventLogArea.append(entry + "\n");
        }
        eventLogArea.append("\n");
        eventLogArea.setCaretPosition(eventLogArea.getDocument().getLength());
    }
    
    private static class InteractionEvent {
        final int day;
        final String description;
        final long timestamp;
        
        InteractionEvent(int day, String description, long timestamp) {
            this.day = day;
            this.description = description;
            this.timestamp = timestamp;
        }
    }
    
    private class AgentCellRenderer extends DefaultListCellRenderer {
        @Override
        public Component getListCellRendererComponent(JList<?> list, Object value, int index,
                                                      boolean isSelected, boolean cellHasFocus) {
            JLabel label = (JLabel) super.getListCellRendererComponent(list, value, index, isSelected, cellHasFocus);
            label.setBorder(new EmptyBorder(8, 8, 8, 8));
            String text = value.toString();
            if (text.contains("(")) {
                String name = text.substring(0, text.indexOf("(")).trim();
                String details = text.substring(text.indexOf("("));
                label.setText("<html><b>" + name + "</b><br><small style='color:#5f6368;'>" + details + "</small></html>");
            }
            return label;
        }
    }

    private class WorldMapPanel extends JPanel {
        private final Color roadColor = new Color(180, 180, 180);
        private final Color grassColor = new Color(180, 215, 175);
        private final Color buildingColor = new Color(200, 200, 210);
        private GradientPaint gradient;

        public WorldMapPanel() {
            setPreferredSize(new Dimension(480, 480));
            setBorder(new EmptyBorder(12, 12, 12, 12));
            setBackground(Color.WHITE);
        }

        @Override
        protected void paintComponent(Graphics g) {
            super.paintComponent(g);
            Graphics2D g2 = (Graphics2D) g.create();
            g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
            g2.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
            g2.setRenderingHint(RenderingHints.KEY_RENDERING, RenderingHints.VALUE_RENDER_QUALITY);

            int width = getWidth();
            int height = getHeight();

            // Sky gradient background
            gradient = new GradientPaint(0, 0, new Color(220, 235, 255), 0, height, new Color(245, 250, 255));
            g2.setPaint(gradient);
            g2.fillRoundRect(0, 0, width, height, 12, 12);

            int gridSize = 12;
            int padding = 36;
            int gridWidth = width - padding * 2;
            int gridHeight = height - padding * 2;
            int cellWidth = gridWidth / gridSize;
            int cellHeight = gridHeight / gridSize;

            // Draw grass/parks background
            g2.setColor(grassColor);
            g2.fillRect(padding, padding, gridWidth, gridHeight);

            // Draw city grid roads (like Northridge street grid)
            g2.setColor(roadColor);
            g2.setStroke(new BasicStroke(3.5f));
            
            // Horizontal roads (representing major E-W streets)
            for (int i = 0; i <= gridSize; i++) {
                int y = padding + i * cellHeight;
                g2.drawLine(padding, y, padding + gridWidth, y);
            }
            
            // Vertical roads (representing major N-S streets)
            for (int i = 0; i <= gridSize; i++) {
                int x = padding + i * cellWidth;
                g2.drawLine(x, padding, x, padding + gridHeight);
            }

            // Draw yellow center line on roads
            g2.setColor(new Color(255, 215, 0));
            g2.setStroke(new BasicStroke(1.0f, BasicStroke.CAP_BUTT, BasicStroke.JOIN_MITER, 
                         10.0f, new float[]{6.0f, 4.0f}, 0.0f));
            for (int i = 0; i <= gridSize; i++) {
                int y = padding + i * cellHeight;
                g2.drawLine(padding, y, padding + gridWidth, y);
            }
            for (int i = 0; i <= gridSize; i++) {
                int x = padding + i * cellWidth;
                g2.drawLine(x, padding, x, padding + gridHeight);
            }

            // Draw city blocks with buildings
            g2.setStroke(new BasicStroke(1.0f));
            for (int i = 0; i < gridSize; i++) {
                for (int j = 0; j < gridSize; j++) {
                    int x = padding + i * cellWidth + 5;
                    int y = padding + j * cellHeight + 5;
                    int blockWidth = cellWidth - 10;
                    int blockHeight = cellHeight - 10;
                    
                    // Draw building blocks
                    g2.setColor(new Color(buildingColor.getRed() + (i * 3), 
                                         buildingColor.getGreen() + (j * 2), 
                                         buildingColor.getBlue()));
                    g2.fillRect(x, y, blockWidth, blockHeight);
                    g2.setColor(new Color(160, 160, 170));
                    g2.drawRect(x, y, blockWidth, blockHeight);
                }
            }

            // Draw locations as prominent buildings
            for (Location location : simulation.getLocations()) {
                Point point = mapToPoint(location.getX(), location.getY(), padding, cellWidth, cellHeight);
                
                // Building shadow
                g2.setColor(new Color(0, 0, 0, 25));
                g2.fillRoundRect(point.x - 22, point.y - 20, 44, 44, 6, 6);
                
                // Building based on type
                Color buildingColor = getBuildingColor(location.getType());
                g2.setColor(buildingColor);
                g2.fillRoundRect(point.x - 24, point.y - 24, 48, 48, 6, 6);
                
                // Building windows
                g2.setColor(new Color(255, 255, 255, 180));
                for (int i = 0; i < 2; i++) {
                    for (int j = 0; j < 2; j++) {
                        g2.fillRect(point.x - 16 + i * 16, point.y - 16 + j * 16, 8, 8);
                    }
                }
                
                // Building outline
                g2.setColor(buildingColor.darker());
                g2.setStroke(new BasicStroke(2.0f));
                g2.drawRoundRect(point.x - 24, point.y - 24, 48, 48, 6, 6);
                
                // Location name background
                g2.setColor(new Color(255, 255, 255, 240));
                FontMetrics fm = g2.getFontMetrics();
                String name = location.getName();
                int textWidth = fm.stringWidth(name);
                g2.fillRoundRect(point.x - textWidth/2 - 6, point.y - 38, textWidth + 12, 18, 8, 8);
                
                // Location name
                g2.setColor(MD_TEXT_PRIMARY);
                g2.setFont(new Font("Roboto", Font.BOLD, 9));
                g2.drawString(name, point.x - textWidth/2, point.y - 26);
            }

            // Draw agents as cars/people on streets
            for (Agent agent : simulation.getAgents()) {
                Point point = mapToPoint(agent.getX(), agent.getY(), padding, cellWidth, cellHeight);
                
                // Agent shadow
                g2.setColor(new Color(0, 0, 0, 40));
                g2.fillOval(point.x - 9, point.y - 9, 18, 18);
                
                // Agent as colored dot (person/car)
                g2.setColor(MD_ACCENT);
                g2.fillOval(point.x - 10, point.y - 10, 20, 20);
                g2.setColor(MD_ACCENT.darker());
                g2.setStroke(new BasicStroke(2.0f));
                g2.drawOval(point.x - 10, point.y - 10, 20, 20);
                
                // Agent initial
                g2.setColor(Color.WHITE);
                g2.setFont(new Font("Roboto", Font.BOLD, 11));
                FontMetrics fm = g2.getFontMetrics();
                String initial = agent.getName().substring(0, 1);
                int textWidth = fm.stringWidth(initial);
                g2.drawString(initial, point.x - textWidth/2, point.y + 4);
            }

            drawCityLegend(g2, width, height);
            g2.dispose();
        }

        private Color getBuildingColor(String type) {
            if (type.equals("Education")) return new Color(100, 150, 200);
            if (type.equals("Shopping")) return new Color(220, 180, 100);
            if (type.equals("Recreation")) return new Color(120, 180, 120);
            if (type.equals("Dining")) return new Color(200, 120, 120);
            if (type.equals("Work")) return new Color(160, 160, 180);
            if (type.equals("Learning")) return new Color(140, 160, 200);
            return new Color(180, 180, 180);
        }

        private Point mapToPoint(int x, int y, int padding, int cellWidth, int cellHeight) {
            int px = padding + x * cellWidth;
            int py = padding + y * cellHeight;
            return new Point(px, py);
        }

        private void drawCityLegend(Graphics2D g2, int width, int height) {
            int legendX = 16;
            int legendY = height - 94;

            g2.setColor(new Color(255, 255, 255, 250));
            g2.fillRoundRect(legendX, legendY, 160, 78, 10, 10);
            g2.setColor(MD_DIVIDER);
            g2.setStroke(new BasicStroke(1.5f));
            g2.drawRoundRect(legendX, legendY, 160, 78, 10, 10);

            g2.setFont(new Font("Roboto", Font.BOLD, 11));
            g2.setColor(MD_TEXT_PRIMARY);
            g2.drawString("Northridge City", legendX + 12, legendY + 18);

            g2.setColor(new Color(100, 150, 200));
            g2.fillRoundRect(legendX + 12, legendY + 26, 16, 16, 4, 4);
            g2.setColor(MD_TEXT_PRIMARY);
            g2.setFont(new Font("Roboto", Font.PLAIN, 10));
            g2.drawString("Building", legendX + 34, legendY + 38);

            g2.setColor(MD_ACCENT);
            g2.fillOval(legendX + 12, legendY + 46, 16, 16);
            g2.setColor(MD_TEXT_PRIMARY);
            g2.drawString("Agent", legendX + 34, legendY + 58);

            g2.setColor(roadColor);
            g2.fillRect(legendX + 12, legendY + 66, 16, 4);
            g2.setColor(MD_TEXT_PRIMARY);
            g2.drawString("Road", legendX + 34, legendY + 71);
        }
    }
    
    private class StatsPanel extends JPanel {
        private final Map<String, JLabel> metrics;
        
        public StatsPanel() {
            setLayout(new BoxLayout(this, BoxLayout.Y_AXIS));
            setBackground(MD_SURFACE);
            metrics = new HashMap<>();
            
            addMetric("Total Agents", "7");
            addMetric("Total Locations", "5");
            addMetric("Total Interactions", "0");
            addMetric("Avg per Day", "0.0");
            addMetric("Most Active", "-");
        }
        
        private void addMetric(String label, String value) {
            JPanel metricCard = new JPanel(new BorderLayout());
            metricCard.setBackground(new Color(MD_PRIMARY.getRed(), MD_PRIMARY.getGreen(), MD_PRIMARY.getBlue(), 8));
            metricCard.setBorder(BorderFactory.createCompoundBorder(
                new LineBorder(MD_DIVIDER, 1, true),
                new EmptyBorder(12, 12, 12, 12)
            ));
            metricCard.setMaximumSize(new Dimension(Integer.MAX_VALUE, 70));
            
            JLabel titleLabel = new JLabel(label);
            titleLabel.setFont(new Font("Roboto", Font.PLAIN, 11));
            titleLabel.setForeground(MD_TEXT_SECONDARY);
            
            JLabel valueLabel = new JLabel(value);
            valueLabel.setFont(new Font("Roboto", Font.BOLD, 20));
            valueLabel.setForeground(MD_PRIMARY);
            
            metrics.put(label, valueLabel);
            
            metricCard.add(titleLabel, BorderLayout.NORTH);
            metricCard.add(valueLabel, BorderLayout.CENTER);
            
            add(metricCard);
            add(Box.createVerticalStrut(12));
        }
        
        public void updateStats() {
            metrics.get("Total Agents").setText(String.valueOf(simulation.getAgents().size()));
            metrics.get("Total Locations").setText(String.valueOf(simulation.getLocations().size()));
            metrics.get("Total Interactions").setText(String.valueOf(interactionHistory.size()));
            
            int days = simulation.getCurrentDay();
            double avg = days > 0 ? (double) interactionHistory.size() / days : 0.0;
            metrics.get("Avg per Day").setText(String.format("%.1f", avg));
            
            String mostActive = findMostActiveAgent();
            metrics.get("Most Active").setText(mostActive);
        }
        
        private String findMostActiveAgent() {
            if (interactionHistory.isEmpty()) return "-";
            
            Map<String, Long> counts = new HashMap<>();
            for (InteractionEvent event : interactionHistory) {
                String desc = event.description;
                if (desc.contains(" -> ")) {
                    String agent = desc.substring(0, desc.indexOf(" -> ")).trim();
                    counts.put(agent, counts.containsKey(agent) ? counts.get(agent) + 1 : 1L);
                }
            }
            
            String mostActive = "-";
            long maxCount = 0;
            for (Map.Entry<String, Long> entry : counts.entrySet()) {
                if (entry.getValue() > maxCount) {
                    maxCount = entry.getValue();
                    mostActive = entry.getKey();
                }
            }
            return mostActive;
        }
    }
    
    private class InteractionTimelinePanel extends JPanel {
        public InteractionTimelinePanel() {
            setBackground(MD_SURFACE);
            setPreferredSize(new Dimension(0, 140));
        }
        
        @Override
        protected void paintComponent(Graphics g) {
            super.paintComponent(g);
            Graphics2D g2 = (Graphics2D) g.create();
            g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
            
            int width = getWidth();
            int height = getHeight();
            int padding = 40;
            int graphHeight = height - padding * 2;
            
            if (interactionHistory.isEmpty()) {
                g2.setColor(MD_TEXT_SECONDARY);
                g2.setFont(new Font("Roboto", Font.ITALIC, 13));
                g2.drawString("No interactions yet. Run a simulation to see timeline.", padding, height / 2);
                g2.dispose();
                return;
            }
            
            // Group by day
            Map<Integer, Long> interactionsByDay = new HashMap<>();
            for (InteractionEvent event : interactionHistory) {
                int day = event.day;
                interactionsByDay.put(day, interactionsByDay.containsKey(day) ? interactionsByDay.get(day) + 1 : 1L);
            }
            
            int maxDay = simulation.getCurrentDay();
            long maxCount = 1L;
            for (Long count : interactionsByDay.values()) {
                if (count > maxCount) {
                    maxCount = count;
                }
            }
            
            int barWidth = Math.max(20, (width - padding * 2) / Math.max(maxDay, 10));
            
            // Draw bars
            for (int day = 1; day <= maxDay; day++) {
                Long countObj = interactionsByDay.get(day);
                long count = countObj != null ? countObj : 0L;
                int barHeight = (int) ((count / (double) maxCount) * graphHeight);
                int x = padding + (day - 1) * barWidth;
                int y = height - padding - barHeight;
                
                GradientPaint barGradient = new GradientPaint(
                    x, y, MD_PRIMARY,
                    x, height - padding, MD_PRIMARY_DARK
                );
                g2.setPaint(barGradient);
                g2.fillRoundRect(x, y, barWidth - 4, barHeight, 6, 6);
                
                // Label
                g2.setColor(MD_TEXT_SECONDARY);
                g2.setFont(new Font("Roboto", Font.PLAIN, 10));
                g2.drawString("D" + day, x + 4, height - padding + 14);
            }
            
            g2.dispose();
        }
    }
    
    private static class ShadowBorder extends AbstractBorder {
        @Override
        public void paintBorder(Component c, Graphics g, int x, int y, int width, int height) {
            Graphics2D g2 = (Graphics2D) g.create();
            g2.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON);
            
            // Subtle shadow
            g2.setColor(new Color(0, 0, 0, 8));
            g2.fillRoundRect(x + 2, y + 2, width - 4, height - 4, 12, 12);
            g2.setColor(new Color(0, 0, 0, 4));
            g2.fillRoundRect(x + 1, y + 1, width - 2, height - 2, 12, 12);
            
            g2.dispose();
        }
        
        @Override
        public Insets getBorderInsets(Component c) {
            return new Insets(4, 4, 4, 4);
        }
    }
}
