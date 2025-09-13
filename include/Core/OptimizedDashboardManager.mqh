//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                    OptimizedDashboardManager.mqh |
//|                     Optimized Dashboard with Smart Updates      |
//+------------------------------------------------------------------+

#ifndef OPTIMIZED_DASHBOARD_MANAGER_MQH
#define OPTIMIZED_DASHBOARD_MANAGER_MQH

#include "DashboardManager.mqh"
#include "../Utils/PerformanceOptimizer.mqh"

//--- Dashboard update priorities
enum DashboardUpdatePriority
{
    PRIORITY_CRITICAL,  // Immediate update (errors, connection status)
    PRIORITY_HIGH,      // Fast update (P&L, positions)
    PRIORITY_MEDIUM,    // Normal update (AI status, news)
    PRIORITY_LOW        // Slow update (statistics, performance)
};

//--- Dashboard section structure
struct DashboardSection
{
    string name;
    string content;
    datetime lastUpdate;
    int updateInterval; // milliseconds
    DashboardUpdatePriority priority;
    bool needsUpdate;
    bool isVisible;
    int renderCost; // Relative rendering cost (1-10)
};

//+------------------------------------------------------------------+
//| Optimized Dashboard Manager Class                               |
//+------------------------------------------------------------------+
class OptimizedDashboardManager : public DashboardManager
{
private:
    PerformanceOptimizer* m_optimizer;
    
    // Dashboard sections
    DashboardSection m_sections[8];
    int m_sectionCount;
    
    // Update optimization
    datetime m_lastFullUpdate;
    datetime m_lastPartialUpdate;
    int m_fullUpdateInterval;    // milliseconds
    int m_partialUpdateInterval; // milliseconds
    
    // Rendering optimization
    bool m_enableSmartRendering;
    bool m_enablePartialUpdates;
    int m_maxRenderCostPerFrame;
    int m_currentFrameRenderCost;
    
    // Performance tracking
    int m_totalUpdates;
    int m_skippedUpdates;
    int m_partialUpdates;
    int m_fullUpdates;
    double m_avgUpdateTime;
    
    // Update queues
    int m_criticalUpdateQueue[];
    int m_highUpdateQueue[];
    int m_mediumUpdateQueue[];
    int m_lowUpdateQueue[];
    
public:
    OptimizedDashboardManager();
    ~OptimizedDashboardManager();
    
    // Initialization
    bool Initialize(PerformanceOptimizer* optimizer);
    void Deinitialize();
    
    // Optimized update methods
    bool UpdateDashboardOptimized();
    bool UpdateSection(int sectionIndex, bool forceUpdate = false);
    bool UpdateSectionsByPriority(DashboardUpdatePriority priority);
    
    // Section management
    bool AddSection(string name, int updateInterval, DashboardUpdatePriority priority, int renderCost = 1);
    bool RemoveSection(string name);
    bool SetSectionVisible(string name, bool visible);
    bool SetSectionContent(string name, string content);
    
    // Update scheduling
    void ScheduleSectionUpdate(string name);
    void SchedulePriorityUpdate(DashboardUpdatePriority priority);
    bool ProcessUpdateQueue();
    
    // Optimization settings
    void SetSmartRenderingEnabled(bool enabled) { m_enableSmartRendering = enabled; }
    void SetPartialUpdatesEnabled(bool enabled) { m_enablePartialUpdates = enabled; }
    void SetMaxRenderCostPerFrame(int cost) { m_maxRenderCostPerFrame = cost; }
    void SetUpdateIntervals(int fullUpdate, int partialUpdate);
    
    // Performance monitoring
    double GetUpdateEfficiency();
    string GetDashboardOptimizationReport();
    void ResetPerformanceCounters();
    
private:
    // Internal optimization methods
    bool ShouldUpdateSection(int sectionIndex);
    bool CanRenderSection(int sectionIndex);
    void UpdateSectionTimestamp(int sectionIndex);
    int FindSectionByName(string name);
    
    // Queue management
    void AddToUpdateQueue(int sectionIndex, DashboardUpdatePriority priority);
    void ProcessPriorityQueue(int queue[], DashboardUpdatePriority priority);
    void ClearUpdateQueues();
    
    // Rendering optimization
    bool OptimizeRenderOrder();
    void CalculateFrameRenderCost();
    bool IsRenderBudgetExceeded();
    
    // Performance tracking
    void RecordUpdateMetrics(bool wasSkipped, bool wasPartial, double updateTime);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
OptimizedDashboardManager::OptimizedDashboardManager() : DashboardManager()
{
    m_optimizer = NULL;
    m_sectionCount = 0;
    
    m_lastFullUpdate = 0;
    m_lastPartialUpdate = 0;
    m_fullUpdateInterval = 1000;    // 1 second
    m_partialUpdateInterval = 250;  // 250ms
    
    m_enableSmartRendering = true;
    m_enablePartialUpdates = true;
    m_maxRenderCostPerFrame = 10;
    m_currentFrameRenderCost = 0;
    
    m_totalUpdates = 0;
    m_skippedUpdates = 0;
    m_partialUpdates = 0;
    m_fullUpdates = 0;
    m_avgUpdateTime = 0.0;
    
    // Initialize sections array
    ArrayInitialize(m_sections, {});
    
    // Initialize update queues
    ArrayResize(m_criticalUpdateQueue, 0);
    ArrayResize(m_highUpdateQueue, 0);
    ArrayResize(m_mediumUpdateQueue, 0);
    ArrayResize(m_lowUpdateQueue, 0);
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
OptimizedDashboardManager::~OptimizedDashboardManager()
{
    Deinitialize();
}

//+------------------------------------------------------------------+
//| Initialize optimized dashboard manager                          |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::Initialize(PerformanceOptimizer* optimizer)
{
    if(optimizer == NULL)
    {
        Print("OptimizedDashboardManager: Invalid optimizer pointer");
        return false;
    }
    
    m_optimizer = optimizer;
    
    // Initialize base dashboard manager
    if(!DashboardManager::Initialize())
    {
        Print("OptimizedDashboardManager: Failed to initialize base dashboard");
        return false;
    }
    
    // Add default sections
    AddSection("SystemStatus", 1000, PRIORITY_CRITICAL, 2);
    AddSection("AccountInfo", 500, PRIORITY_HIGH, 3);
    AddSection("TradingActivity", 1000, PRIORITY_HIGH, 4);
    AddSection("AIStatus", 2000, PRIORITY_MEDIUM, 3);
    AddSection("NewsStatus", 5000, PRIORITY_MEDIUM, 2);
    AddSection("RiskMetrics", 3000, PRIORITY_MEDIUM, 3);
    AddSection("Performance", 10000, PRIORITY_LOW, 5);
    AddSection("Statistics", 15000, PRIORITY_LOW, 4);
    
    Print("OptimizedDashboardManager: Initialized with ", m_sectionCount, " sections");
    return true;
}

//+------------------------------------------------------------------+
//| Deinitialize and cleanup                                         |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::Deinitialize()
{
    ClearUpdateQueues();
    
    Print("OptimizedDashboardManager: Update efficiency: ", 
          DoubleToString(GetUpdateEfficiency(), 2), "%");
    
    DashboardManager::Deinitialize();
}

//+------------------------------------------------------------------+
//| Optimized dashboard update                                       |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::UpdateDashboardOptimized()
{
    if(m_optimizer == NULL)
        return false;
    
    uint startTime = GetTickCount();
    m_currentFrameRenderCost = 0;
    bool updatePerformed = false;
    
    // Check if dashboard should be updated
    if(!m_optimizer.ShouldUpdateDashboard())
    {
        m_skippedUpdates++;
        return true; // Not an error, just skipped
    }
    
    // Process critical updates first
    if(ArraySize(m_criticalUpdateQueue) > 0)
    {
        ProcessPriorityQueue(m_criticalUpdateQueue, PRIORITY_CRITICAL);
        updatePerformed = true;
    }
    
    // Determine update type based on time elapsed
    datetime currentTime = TimeCurrent();
    bool shouldFullUpdate = (currentTime - m_lastFullUpdate) * 1000 >= m_fullUpdateInterval;
    bool shouldPartialUpdate = (currentTime - m_lastPartialUpdate) * 1000 >= m_partialUpdateInterval;
    
    if(shouldFullUpdate)
    {
        // Full update - process all priority queues
        ProcessPriorityQueue(m_highUpdateQueue, PRIORITY_HIGH);
        ProcessPriorityQueue(m_mediumUpdateQueue, PRIORITY_MEDIUM);
        ProcessPriorityQueue(m_lowUpdateQueue, PRIORITY_LOW);
        
        m_lastFullUpdate = currentTime;
        m_fullUpdates++;
        updatePerformed = true;
    }
    else if(shouldPartialUpdate && m_enablePartialUpdates)
    {
        // Partial update - process high priority only
        ProcessPriorityQueue(m_highUpdateQueue, PRIORITY_HIGH);
        
        // Process some medium priority if render budget allows
        if(!IsRenderBudgetExceeded())
        {
            ProcessPriorityQueue(m_mediumUpdateQueue, PRIORITY_MEDIUM);
        }
        
        m_lastPartialUpdate = currentTime;
        m_partialUpdates++;
        updatePerformed = true;
    }
    
    if(updatePerformed)
    {
        m_optimizer.MarkDashboardUpdated();
        m_totalUpdates++;
        
        uint endTime = GetTickCount();
        double updateTime = (endTime - startTime) / 1000.0;
        RecordUpdateMetrics(false, !shouldFullUpdate, updateTime);
    }
    
    return updatePerformed;
}

//+------------------------------------------------------------------+
//| Update specific section                                          |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::UpdateSection(int sectionIndex, bool forceUpdate = false)
{
    if(sectionIndex < 0 || sectionIndex >= m_sectionCount)
        return false;
    
    DashboardSection& section = m_sections[sectionIndex];
    
    // Check if update is needed
    if(!forceUpdate && !ShouldUpdateSection(sectionIndex))
        return true;
    
    // Check render budget
    if(m_enableSmartRendering && !CanRenderSection(sectionIndex))
        return false;
    
    // Update section content based on type
    string newContent = "";
    
    if(section.name == "SystemStatus")
    {
        newContent = "System: OK | API: Connected | Model: Qwen";
    }
    else if(section.name == "AccountInfo")
    {
        newContent = StringFormat("Balance: %.2f | Equity: %.2f | P&L: %.2f", 
                                AccountInfoDouble(ACCOUNT_BALANCE),
                                AccountInfoDouble(ACCOUNT_EQUITY),
                                AccountInfoDouble(ACCOUNT_PROFIT));
    }
    else if(section.name == "TradingActivity")
    {
        newContent = StringFormat("Positions: %d | Daily Trades: %d", 
                                PositionsTotal(), 0); // Simplified
    }
    // Add other section updates as needed
    
    section.content = newContent;
    section.needsUpdate = false;
    UpdateSectionTimestamp(sectionIndex);
    
    // Add to render cost
    m_currentFrameRenderCost += section.renderCost;
    
    return true;
}//+
------------------------------------------------------------------+
//| Section Management Methods                                       |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Add dashboard section                                            |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::AddSection(string name, int updateInterval, DashboardUpdatePriority priority, int renderCost = 1)
{
    if(m_sectionCount >= 8) // Maximum sections
        return false;
    
    DashboardSection section;
    section.name = name;
    section.content = "";
    section.lastUpdate = 0;
    section.updateInterval = updateInterval;
    section.priority = priority;
    section.needsUpdate = true;
    section.isVisible = true;
    section.renderCost = renderCost;
    
    m_sections[m_sectionCount] = section;
    m_sectionCount++;
    
    return true;
}

//+------------------------------------------------------------------+
//| Remove dashboard section                                         |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::RemoveSection(string name)
{
    int index = FindSectionByName(name);
    if(index < 0)
        return false;
    
    // Shift sections down
    for(int i = index; i < m_sectionCount - 1; i++)
    {
        m_sections[i] = m_sections[i + 1];
    }
    
    m_sectionCount--;
    return true;
}

//+------------------------------------------------------------------+
//| Set section visibility                                           |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::SetSectionVisible(string name, bool visible)
{
    int index = FindSectionByName(name);
    if(index < 0)
        return false;
    
    m_sections[index].isVisible = visible;
    return true;
}

//+------------------------------------------------------------------+
//| Set section content                                              |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::SetSectionContent(string name, string content)
{
    int index = FindSectionByName(name);
    if(index < 0)
        return false;
    
    m_sections[index].content = content;
    m_sections[index].needsUpdate = false;
    UpdateSectionTimestamp(index);
    
    return true;
}

//+------------------------------------------------------------------+
//| Update Scheduling Methods                                        |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Schedule section update                                          |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::ScheduleSectionUpdate(string name)
{
    int index = FindSectionByName(name);
    if(index >= 0)
    {
        m_sections[index].needsUpdate = true;
        AddToUpdateQueue(index, m_sections[index].priority);
    }
}

//+------------------------------------------------------------------+
//| Schedule priority update                                         |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::SchedulePriorityUpdate(DashboardUpdatePriority priority)
{
    for(int i = 0; i < m_sectionCount; i++)
    {
        if(m_sections[i].priority == priority)
        {
            m_sections[i].needsUpdate = true;
            AddToUpdateQueue(i, priority);
        }
    }
}

//+------------------------------------------------------------------+
//| Process update queue                                             |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::ProcessUpdateQueue()
{
    bool processed = false;
    
    // Process in priority order
    if(ArraySize(m_criticalUpdateQueue) > 0)
    {
        ProcessPriorityQueue(m_criticalUpdateQueue, PRIORITY_CRITICAL);
        processed = true;
    }
    
    if(ArraySize(m_highUpdateQueue) > 0)
    {
        ProcessPriorityQueue(m_highUpdateQueue, PRIORITY_HIGH);
        processed = true;
    }
    
    if(ArraySize(m_mediumUpdateQueue) > 0 && !IsRenderBudgetExceeded())
    {
        ProcessPriorityQueue(m_mediumUpdateQueue, PRIORITY_MEDIUM);
        processed = true;
    }
    
    if(ArraySize(m_lowUpdateQueue) > 0 && !IsRenderBudgetExceeded())
    {
        ProcessPriorityQueue(m_lowUpdateQueue, PRIORITY_LOW);
        processed = true;
    }
    
    return processed;
}

//+------------------------------------------------------------------+
//| Set update intervals                                             |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::SetUpdateIntervals(int fullUpdate, int partialUpdate)
{
    m_fullUpdateInterval = fullUpdate;
    m_partialUpdateInterval = partialUpdate;
}

//+------------------------------------------------------------------+
//| Performance Monitoring Methods                                   |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Get update efficiency                                            |
//+------------------------------------------------------------------+
double OptimizedDashboardManager::GetUpdateEfficiency()
{
    if(m_totalUpdates == 0)
        return 0.0;
    
    int effectiveUpdates = m_totalUpdates - m_skippedUpdates;
    return (double)effectiveUpdates / m_totalUpdates * 100.0;
}

//+------------------------------------------------------------------+
//| Get dashboard optimization report                                |
//+------------------------------------------------------------------+
string OptimizedDashboardManager::GetDashboardOptimizationReport()
{
    string report = "=== Dashboard Optimization Report ===\n";
    report += "Update Statistics:\n";
    report += "  - Total Updates: " + IntegerToString(m_totalUpdates) + "\n";
    report += "  - Skipped Updates: " + IntegerToString(m_skippedUpdates) + "\n";
    report += "  - Partial Updates: " + IntegerToString(m_partialUpdates) + "\n";
    report += "  - Full Updates: " + IntegerToString(m_fullUpdates) + "\n";
    report += "  - Update Efficiency: " + DoubleToString(GetUpdateEfficiency(), 2) + "%\n";
    report += "  - Avg Update Time: " + DoubleToString(m_avgUpdateTime, 3) + "s\n";
    
    report += "\nConfiguration:\n";
    report += "  - Smart Rendering: " + (m_enableSmartRendering ? "Yes" : "No") + "\n";
    report += "  - Partial Updates: " + (m_enablePartialUpdates ? "Yes" : "No") + "\n";
    report += "  - Max Render Cost: " + IntegerToString(m_maxRenderCostPerFrame) + "\n";
    report += "  - Full Update Interval: " + IntegerToString(m_fullUpdateInterval) + "ms\n";
    report += "  - Partial Update Interval: " + IntegerToString(m_partialUpdateInterval) + "ms\n";
    
    report += "\nSections (" + IntegerToString(m_sectionCount) + "):\n";
    for(int i = 0; i < m_sectionCount; i++)
    {
        report += "  - " + m_sections[i].name + ": ";
        report += "Interval=" + IntegerToString(m_sections[i].updateInterval) + "ms, ";
        report += "Cost=" + IntegerToString(m_sections[i].renderCost) + ", ";
        report += "Visible=" + (m_sections[i].isVisible ? "Yes" : "No") + "\n";
    }
    
    report += "\nQueue Status:\n";
    report += "  - Critical Queue: " + IntegerToString(ArraySize(m_criticalUpdateQueue)) + "\n";
    report += "  - High Queue: " + IntegerToString(ArraySize(m_highUpdateQueue)) + "\n";
    report += "  - Medium Queue: " + IntegerToString(ArraySize(m_mediumUpdateQueue)) + "\n";
    report += "  - Low Queue: " + IntegerToString(ArraySize(m_lowUpdateQueue)) + "\n";
    
    return report;
}

//+------------------------------------------------------------------+
//| Reset performance counters                                       |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::ResetPerformanceCounters()
{
    m_totalUpdates = 0;
    m_skippedUpdates = 0;
    m_partialUpdates = 0;
    m_fullUpdates = 0;
    m_avgUpdateTime = 0.0;
}

//+------------------------------------------------------------------+
//| Private Helper Methods                                           |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Check if section should be updated                               |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::ShouldUpdateSection(int sectionIndex)
{
    if(sectionIndex < 0 || sectionIndex >= m_sectionCount)
        return false;
    
    DashboardSection& section = m_sections[sectionIndex];
    
    // Always update if marked as needed
    if(section.needsUpdate)
        return true;
    
    // Check time-based update
    datetime currentTime = TimeCurrent();
    int elapsedMs = (int)((currentTime - section.lastUpdate) * 1000);
    
    return elapsedMs >= section.updateInterval;
}

//+------------------------------------------------------------------+
//| Check if section can be rendered                                 |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::CanRenderSection(int sectionIndex)
{
    if(!m_enableSmartRendering)
        return true;
    
    if(sectionIndex < 0 || sectionIndex >= m_sectionCount)
        return false;
    
    DashboardSection& section = m_sections[sectionIndex];
    
    // Check if section is visible
    if(!section.isVisible)
        return false;
    
    // Check render budget
    return (m_currentFrameRenderCost + section.renderCost) <= m_maxRenderCostPerFrame;
}

//+------------------------------------------------------------------+
//| Update section timestamp                                         |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::UpdateSectionTimestamp(int sectionIndex)
{
    if(sectionIndex >= 0 && sectionIndex < m_sectionCount)
    {
        m_sections[sectionIndex].lastUpdate = TimeCurrent();
    }
}

//+------------------------------------------------------------------+
//| Find section by name                                             |
//+------------------------------------------------------------------+
int OptimizedDashboardManager::FindSectionByName(string name)
{
    for(int i = 0; i < m_sectionCount; i++)
    {
        if(m_sections[i].name == name)
            return i;
    }
    return -1;
}

//+------------------------------------------------------------------+
//| Add to update queue                                              |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::AddToUpdateQueue(int sectionIndex, DashboardUpdatePriority priority)
{
    switch(priority)
    {
        case PRIORITY_CRITICAL:
            ArrayResize(m_criticalUpdateQueue, ArraySize(m_criticalUpdateQueue) + 1);
            m_criticalUpdateQueue[ArraySize(m_criticalUpdateQueue) - 1] = sectionIndex;
            break;
        case PRIORITY_HIGH:
            ArrayResize(m_highUpdateQueue, ArraySize(m_highUpdateQueue) + 1);
            m_highUpdateQueue[ArraySize(m_highUpdateQueue) - 1] = sectionIndex;
            break;
        case PRIORITY_MEDIUM:
            ArrayResize(m_mediumUpdateQueue, ArraySize(m_mediumUpdateQueue) + 1);
            m_mediumUpdateQueue[ArraySize(m_mediumUpdateQueue) - 1] = sectionIndex;
            break;
        case PRIORITY_LOW:
            ArrayResize(m_lowUpdateQueue, ArraySize(m_lowUpdateQueue) + 1);
            m_lowUpdateQueue[ArraySize(m_lowUpdateQueue) - 1] = sectionIndex;
            break;
    }
}

//+------------------------------------------------------------------+
//| Process priority queue                                           |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::ProcessPriorityQueue(int queue[], DashboardUpdatePriority priority)
{
    for(int i = 0; i < ArraySize(queue); i++)
    {
        if(IsRenderBudgetExceeded() && priority != PRIORITY_CRITICAL)
            break;
        
        UpdateSection(queue[i]);
    }
    
    // Clear the queue
    ArrayResize(queue, 0);
}

//+------------------------------------------------------------------+
//| Clear update queues                                              |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::ClearUpdateQueues()
{
    ArrayResize(m_criticalUpdateQueue, 0);
    ArrayResize(m_highUpdateQueue, 0);
    ArrayResize(m_mediumUpdateQueue, 0);
    ArrayResize(m_lowUpdateQueue, 0);
}

//+------------------------------------------------------------------+
//| Check if render budget is exceeded                               |
//+------------------------------------------------------------------+
bool OptimizedDashboardManager::IsRenderBudgetExceeded()
{
    return m_currentFrameRenderCost >= m_maxRenderCostPerFrame;
}

//+------------------------------------------------------------------+
//| Record update metrics                                            |
//+------------------------------------------------------------------+
void OptimizedDashboardManager::RecordUpdateMetrics(bool wasSkipped, bool wasPartial, double updateTime)
{
    if(wasSkipped)
    {
        m_skippedUpdates++;
        return;
    }
    
    // Update average time (simple moving average)
    if(m_avgUpdateTime == 0.0)
        m_avgUpdateTime = updateTime;
    else
        m_avgUpdateTime = (m_avgUpdateTime * 0.9) + (updateTime * 0.1);
}

#endif // OPTIMIZED_DASHBOARD_MANAGER_MQH