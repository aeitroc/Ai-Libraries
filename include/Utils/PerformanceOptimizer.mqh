//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                        PerformanceOptimizer.mqh |
//|                     Performance Optimization and Caching System |
//+------------------------------------------------------------------+

#ifndef PERFORMANCE_OPTIMIZER_MQH
#define PERFORMANCE_OPTIMIZER_MQH

#include <Object.mqh>

//--- Cache entry structure
struct CacheEntry
{
    string key;
    string value;
    datetime timestamp;
    int accessCount;
    bool isValid;
};

//--- API throttling structure
struct APIThrottleInfo
{
    datetime lastRequest;
    int requestCount;
    int requestsPerMinute;
    int maxRequestsPerMinute;
    bool isThrottled;
};

//--- Memory pool structure for market data
struct MemoryPool
{
    double priceData[];
    int indicatorData[];
    string stringData[];
    int poolSize;
    int usedSize;
    datetime lastCleanup;
};

//+------------------------------------------------------------------+
//| Performance Optimizer Class                                     |
//+------------------------------------------------------------------+
class PerformanceOptimizer : public CObject
{
private:
    // Cache management
    CacheEntry m_cache[];
    int m_maxCacheSize;
    int m_cacheHits;
    int m_cacheMisses;
    datetime m_lastCacheCleanup;
    int m_cacheCleanupInterval; // seconds
    
    // API throttling
    APIThrottleInfo m_apiThrottle;
    
    // Memory management
    MemoryPool m_memoryPool;
    int m_memoryCleanupInterval; // seconds
    
    // Dashboard optimization
    datetime m_lastDashboardUpdate;
    int m_dashboardUpdateInterval; // milliseconds
    bool m_dashboardNeedsUpdate;
    
    // Performance metrics
    int m_totalCacheRequests;
    double m_avgCacheHitRate;
    int m_memoryAllocations;
    int m_memoryDeallocations;
    
public:
    PerformanceOptimizer();
    ~PerformanceOptimizer();
    
    // Initialization
    bool Initialize(int maxCacheSize = 100, int maxRequestsPerMinute = 60);
    void Deinitialize();
    
    // Cache management
    bool CacheSet(string key, string value, int ttlSeconds = 300);
    string CacheGet(string key);
    bool CacheExists(string key);
    void CacheInvalidate(string key);
    void CacheClear();
    void CacheCleanup();
    
    // API throttling
    bool CanMakeAPIRequest();
    void RecordAPIRequest();
    int GetRemainingRequests();
    int GetSecondsUntilReset();
    
    // Memory management
    bool AllocateMemoryPool(int size);
    void CleanupMemoryPool();
    double* GetPriceDataBuffer(int size);
    void ReleasePriceDataBuffer();
    
    // Dashboard optimization
    bool ShouldUpdateDashboard();
    void MarkDashboardUpdated();
    void SetDashboardUpdateNeeded();
    
    // Performance metrics
    double GetCacheHitRate();
    int GetCacheSize();
    string GetPerformanceReport();
    void ResetMetrics();
    
private:
    // Internal methods
    int FindCacheEntry(string key);
    void RemoveOldestCacheEntry();
    bool IsCacheEntryExpired(const CacheEntry& entry, int ttlSeconds);
    void UpdateCacheMetrics();
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
PerformanceOptimizer::PerformanceOptimizer()
{
    m_maxCacheSize = 100;
    m_cacheHits = 0;
    m_cacheMisses = 0;
    m_lastCacheCleanup = 0;
    m_cacheCleanupInterval = 300; // 5 minutes
    
    // Initialize API throttling
    m_apiThrottle.lastRequest = 0;
    m_apiThrottle.requestCount = 0;
    m_apiThrottle.requestsPerMinute = 0;
    m_apiThrottle.maxRequestsPerMinute = 60;
    m_apiThrottle.isThrottled = false;
    
    // Initialize memory pool
    m_memoryPool.poolSize = 0;
    m_memoryPool.usedSize = 0;
    m_memoryPool.lastCleanup = 0;
    m_memoryCleanupInterval = 600; // 10 minutes
    
    // Initialize dashboard optimization
    m_lastDashboardUpdate = 0;
    m_dashboardUpdateInterval = 1000; // 1 second
    m_dashboardNeedsUpdate = true;
    
    // Initialize performance metrics
    m_totalCacheRequests = 0;
    m_avgCacheHitRate = 0.0;
    m_memoryAllocations = 0;
    m_memoryDeallocations = 0;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
PerformanceOptimizer::~PerformanceOptimizer()
{
    Deinitialize();
}

//+------------------------------------------------------------------+
//| Initialize performance optimizer                                 |
//+------------------------------------------------------------------+
bool PerformanceOptimizer::Initialize(int maxCacheSize = 100, int maxRequestsPerMinute = 60)
{
    m_maxCacheSize = maxCacheSize;
    m_apiThrottle.maxRequestsPerMinute = maxRequestsPerMinute;
    
    // Initialize cache array
    ArrayResize(m_cache, m_maxCacheSize);
    ArrayInitialize(m_cache, {});
    
    // Initialize memory pool
    if(!AllocateMemoryPool(1000)) // Default pool size
    {
        Print("PerformanceOptimizer: Failed to allocate memory pool");
        return false;
    }
    
    Print("PerformanceOptimizer: Initialized with cache size ", m_maxCacheSize, 
          " and API limit ", maxRequestsPerMinute, " requests/minute");
    
    return true;
}

//+------------------------------------------------------------------+
//| Deinitialize and cleanup                                         |
//+------------------------------------------------------------------+
void PerformanceOptimizer::Deinitialize()
{
    CacheClear();
    CleanupMemoryPool();
    
    Print("PerformanceOptimizer: Deinitialized. Final stats - Cache hits: ", m_cacheHits,
          ", Cache misses: ", m_cacheMisses, ", Hit rate: ", 
          DoubleToString(GetCacheHitRate(), 2), "%");
}//
+------------------------------------------------------------------+
//| Cache Management Methods                                         |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Set cache entry with TTL                                         |
//+------------------------------------------------------------------+
bool PerformanceOptimizer::CacheSet(string key, string value, int ttlSeconds = 300)
{
    if(key == "" || ArraySize(m_cache) == 0)
        return false;
    
    // Check if entry already exists
    int index = FindCacheEntry(key);
    
    if(index >= 0)
    {
        // Update existing entry
        m_cache[index].value = value;
        m_cache[index].timestamp = TimeCurrent();
        m_cache[index].accessCount++;
        m_cache[index].isValid = true;
    }
    else
    {
        // Find empty slot or remove oldest entry
        index = -1;
        for(int i = 0; i < ArraySize(m_cache); i++)
        {
            if(!m_cache[i].isValid || m_cache[i].key == "")
            {
                index = i;
                break;
            }
        }
        
        if(index < 0)
        {
            RemoveOldestCacheEntry();
            index = ArraySize(m_cache) - 1;
        }
        
        // Set new entry
        m_cache[index].key = key;
        m_cache[index].value = value;
        m_cache[index].timestamp = TimeCurrent();
        m_cache[index].accessCount = 1;
        m_cache[index].isValid = true;
    }
    
    // Periodic cleanup
    if(TimeCurrent() - m_lastCacheCleanup > m_cacheCleanupInterval)
    {
        CacheCleanup();
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Get cache entry                                                  |
//+------------------------------------------------------------------+
string PerformanceOptimizer::CacheGet(string key)
{
    m_totalCacheRequests++;
    
    int index = FindCacheEntry(key);
    if(index >= 0 && m_cache[index].isValid)
    {
        // Check if entry is expired (default 5 minutes)
        if(!IsCacheEntryExpired(m_cache[index], 300))
        {
            m_cache[index].accessCount++;
            m_cacheHits++;
            UpdateCacheMetrics();
            return m_cache[index].value;
        }
        else
        {
            // Entry expired, invalidate it
            m_cache[index].isValid = false;
        }
    }
    
    m_cacheMisses++;
    UpdateCacheMetrics();
    return "";
}

//+------------------------------------------------------------------+
//| Check if cache entry exists and is valid                        |
//+------------------------------------------------------------------+
bool PerformanceOptimizer::CacheExists(string key)
{
    int index = FindCacheEntry(key);
    return (index >= 0 && m_cache[index].isValid && !IsCacheEntryExpired(m_cache[index], 300));
}

//+------------------------------------------------------------------+
//| Invalidate specific cache entry                                  |
//+------------------------------------------------------------------+
void PerformanceOptimizer::CacheInvalidate(string key)
{
    int index = FindCacheEntry(key);
    if(index >= 0)
    {
        m_cache[index].isValid = false;
        m_cache[index].key = "";
        m_cache[index].value = "";
    }
}

//+------------------------------------------------------------------+
//| Clear all cache entries                                          |
//+------------------------------------------------------------------+
void PerformanceOptimizer::CacheClear()
{
    for(int i = 0; i < ArraySize(m_cache); i++)
    {
        m_cache[i].isValid = false;
        m_cache[i].key = "";
        m_cache[i].value = "";
        m_cache[i].accessCount = 0;
    }
}

//+------------------------------------------------------------------+
//| Cleanup expired cache entries                                    |
//+------------------------------------------------------------------+
void PerformanceOptimizer::CacheCleanup()
{
    int removedCount = 0;
    datetime currentTime = TimeCurrent();
    
    for(int i = 0; i < ArraySize(m_cache); i++)
    {
        if(m_cache[i].isValid && IsCacheEntryExpired(m_cache[i], 300))
        {
            m_cache[i].isValid = false;
            m_cache[i].key = "";
            m_cache[i].value = "";
            removedCount++;
        }
    }
    
    m_lastCacheCleanup = currentTime;
    
    if(removedCount > 0)
    {
        Print("PerformanceOptimizer: Cleaned up ", removedCount, " expired cache entries");
    }
}

//+------------------------------------------------------------------+
//| API Throttling Methods                                           |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Check if API request can be made                                 |
//+------------------------------------------------------------------+
bool PerformanceOptimizer::CanMakeAPIRequest()
{
    datetime currentTime = TimeCurrent();
    
    // Reset counter if more than a minute has passed
    if(currentTime - m_apiThrottle.lastRequest > 60)
    {
        m_apiThrottle.requestCount = 0;
        m_apiThrottle.requestsPerMinute = 0;
        m_apiThrottle.isThrottled = false;
    }
    
    // Check if under limit
    if(m_apiThrottle.requestCount < m_apiThrottle.maxRequestsPerMinute)
    {
        return true;
    }
    
    m_apiThrottle.isThrottled = true;
    return false;
}

//+------------------------------------------------------------------+
//| Record API request                                               |
//+------------------------------------------------------------------+
void PerformanceOptimizer::RecordAPIRequest()
{
    datetime currentTime = TimeCurrent();
    
    m_apiThrottle.lastRequest = currentTime;
    m_apiThrottle.requestCount++;
    m_apiThrottle.requestsPerMinute++;
    
    if(m_apiThrottle.requestCount >= m_apiThrottle.maxRequestsPerMinute)
    {
        m_apiThrottle.isThrottled = true;
    }
}

//+------------------------------------------------------------------+
//| Get remaining API requests                                       |
//+------------------------------------------------------------------+
int PerformanceOptimizer::GetRemainingRequests()
{
    return MathMax(0, m_apiThrottle.maxRequestsPerMinute - m_apiThrottle.requestCount);
}

//+------------------------------------------------------------------+
//| Get seconds until API limit resets                              |
//+------------------------------------------------------------------+
int PerformanceOptimizer::GetSecondsUntilReset()
{
    if(m_apiThrottle.lastRequest == 0)
        return 0;
    
    int elapsed = (int)(TimeCurrent() - m_apiThrottle.lastRequest);
    return MathMax(0, 60 - elapsed);
}

//+------------------------------------------------------------------+
//| Memory Management Methods                                        |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Allocate memory pool                                             |
//+------------------------------------------------------------------+
bool PerformanceOptimizer::AllocateMemoryPool(int size)
{
    m_memoryPool.poolSize = size;
    
    // Allocate arrays
    if(ArrayResize(m_memoryPool.priceData, size) < 0)
        return false;
    if(ArrayResize(m_memoryPool.indicatorData, size) < 0)
        return false;
    if(ArrayResize(m_memoryPool.stringData, size / 10) < 0) // Smaller for strings
        return false;
    
    m_memoryPool.usedSize = 0;
    m_memoryPool.lastCleanup = TimeCurrent();
    m_memoryAllocations++;
    
    return true;
}

//+------------------------------------------------------------------+
//| Cleanup memory pool                                              |
//+------------------------------------------------------------------+
void PerformanceOptimizer::CleanupMemoryPool()
{
    ArrayFree(m_memoryPool.priceData);
    ArrayFree(m_memoryPool.indicatorData);
    ArrayFree(m_memoryPool.stringData);
    
    m_memoryPool.poolSize = 0;
    m_memoryPool.usedSize = 0;
    m_memoryDeallocations++;
}

//+------------------------------------------------------------------+
//| Get price data buffer                                            |
//+------------------------------------------------------------------+
double* PerformanceOptimizer::GetPriceDataBuffer(int size)
{
    if(size > ArraySize(m_memoryPool.priceData))
    {
        // Resize if needed
        if(ArrayResize(m_memoryPool.priceData, size) < 0)
            return NULL;
        m_memoryPool.poolSize = size;
    }
    
    m_memoryPool.usedSize = size;
    return m_memoryPool.priceData;
}

//+------------------------------------------------------------------+
//| Release price data buffer                                        |
//+------------------------------------------------------------------+
void PerformanceOptimizer::ReleasePriceDataBuffer()
{
    // Mark as unused but don't deallocate for reuse
    m_memoryPool.usedSize = 0;
    
    // Periodic cleanup
    if(TimeCurrent() - m_memoryPool.lastCleanup > m_memoryCleanupInterval)
    {
        // Reset arrays to free unused memory
        ArrayInitialize(m_memoryPool.priceData, 0.0);
        ArrayInitialize(m_memoryPool.indicatorData, 0);
        m_memoryPool.lastCleanup = TimeCurrent();
    }
}//+-------
-----------------------------------------------------------+
//| Dashboard Optimization Methods                                   |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Check if dashboard should be updated                             |
//+------------------------------------------------------------------+
bool PerformanceOptimizer::ShouldUpdateDashboard()
{
    datetime currentTime = TimeCurrent();
    int elapsedMs = (int)((currentTime - m_lastDashboardUpdate) * 1000);
    
    return (m_dashboardNeedsUpdate && elapsedMs >= m_dashboardUpdateInterval);
}

//+------------------------------------------------------------------+
//| Mark dashboard as updated                                        |
//+------------------------------------------------------------------+
void PerformanceOptimizer::MarkDashboardUpdated()
{
    m_lastDashboardUpdate = TimeCurrent();
    m_dashboardNeedsUpdate = false;
}

//+------------------------------------------------------------------+
//| Set dashboard update needed flag                                 |
//+------------------------------------------------------------------+
void PerformanceOptimizer::SetDashboardUpdateNeeded()
{
    m_dashboardNeedsUpdate = true;
}

//+------------------------------------------------------------------+
//| Performance Metrics Methods                                      |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Get cache hit rate                                               |
//+------------------------------------------------------------------+
double PerformanceOptimizer::GetCacheHitRate()
{
    if(m_totalCacheRequests == 0)
        return 0.0;
    
    return (double)m_cacheHits / m_totalCacheRequests * 100.0;
}

//+------------------------------------------------------------------+
//| Get current cache size                                           |
//+------------------------------------------------------------------+
int PerformanceOptimizer::GetCacheSize()
{
    int count = 0;
    for(int i = 0; i < ArraySize(m_cache); i++)
    {
        if(m_cache[i].isValid)
            count++;
    }
    return count;
}

//+------------------------------------------------------------------+
//| Get performance report                                           |
//+------------------------------------------------------------------+
string PerformanceOptimizer::GetPerformanceReport()
{
    string report = "=== Performance Optimizer Report ===\n";
    report += "Cache Statistics:\n";
    report += "  - Hit Rate: " + DoubleToString(GetCacheHitRate(), 2) + "%\n";
    report += "  - Total Requests: " + IntegerToString(m_totalCacheRequests) + "\n";
    report += "  - Cache Hits: " + IntegerToString(m_cacheHits) + "\n";
    report += "  - Cache Misses: " + IntegerToString(m_cacheMisses) + "\n";
    report += "  - Current Size: " + IntegerToString(GetCacheSize()) + "/" + IntegerToString(m_maxCacheSize) + "\n";
    
    report += "\nAPI Throttling:\n";
    report += "  - Requests This Minute: " + IntegerToString(m_apiThrottle.requestCount) + "/" + IntegerToString(m_apiThrottle.maxRequestsPerMinute) + "\n";
    report += "  - Remaining Requests: " + IntegerToString(GetRemainingRequests()) + "\n";
    report += "  - Seconds Until Reset: " + IntegerToString(GetSecondsUntilReset()) + "\n";
    report += "  - Is Throttled: " + (m_apiThrottle.isThrottled ? "Yes" : "No") + "\n";
    
    report += "\nMemory Management:\n";
    report += "  - Pool Size: " + IntegerToString(m_memoryPool.poolSize) + "\n";
    report += "  - Used Size: " + IntegerToString(m_memoryPool.usedSize) + "\n";
    report += "  - Allocations: " + IntegerToString(m_memoryAllocations) + "\n";
    report += "  - Deallocations: " + IntegerToString(m_memoryDeallocations) + "\n";
    
    report += "\nDashboard Optimization:\n";
    report += "  - Update Interval: " + IntegerToString(m_dashboardUpdateInterval) + "ms\n";
    report += "  - Needs Update: " + (m_dashboardNeedsUpdate ? "Yes" : "No") + "\n";
    report += "  - Last Update: " + TimeToString(m_lastDashboardUpdate) + "\n";
    
    return report;
}

//+------------------------------------------------------------------+
//| Reset performance metrics                                        |
//+------------------------------------------------------------------+
void PerformanceOptimizer::ResetMetrics()
{
    m_cacheHits = 0;
    m_cacheMisses = 0;
    m_totalCacheRequests = 0;
    m_avgCacheHitRate = 0.0;
    m_memoryAllocations = 0;
    m_memoryDeallocations = 0;
    
    m_apiThrottle.requestCount = 0;
    m_apiThrottle.requestsPerMinute = 0;
    m_apiThrottle.isThrottled = false;
}

//+------------------------------------------------------------------+
//| Private Helper Methods                                           |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Find cache entry by key                                          |
//+------------------------------------------------------------------+
int PerformanceOptimizer::FindCacheEntry(string key)
{
    for(int i = 0; i < ArraySize(m_cache); i++)
    {
        if(m_cache[i].isValid && m_cache[i].key == key)
            return i;
    }
    return -1;
}

//+------------------------------------------------------------------+
//| Remove oldest cache entry                                        |
//+------------------------------------------------------------------+
void PerformanceOptimizer::RemoveOldestCacheEntry()
{
    if(ArraySize(m_cache) == 0)
        return;
    
    int oldestIndex = 0;
    datetime oldestTime = m_cache[0].timestamp;
    
    for(int i = 1; i < ArraySize(m_cache); i++)
    {
        if(m_cache[i].isValid && m_cache[i].timestamp < oldestTime)
        {
            oldestTime = m_cache[i].timestamp;
            oldestIndex = i;
        }
    }
    
    // Clear the oldest entry
    m_cache[oldestIndex].isValid = false;
    m_cache[oldestIndex].key = "";
    m_cache[oldestIndex].value = "";
    m_cache[oldestIndex].accessCount = 0;
}

//+------------------------------------------------------------------+
//| Check if cache entry is expired                                  |
//+------------------------------------------------------------------+
bool PerformanceOptimizer::IsCacheEntryExpired(const CacheEntry& entry, int ttlSeconds)
{
    return (TimeCurrent() - entry.timestamp) > ttlSeconds;
}

//+------------------------------------------------------------------+
//| Update cache metrics                                             |
//+------------------------------------------------------------------+
void PerformanceOptimizer::UpdateCacheMetrics()
{
    if(m_totalCacheRequests > 0)
    {
        m_avgCacheHitRate = (double)m_cacheHits / m_totalCacheRequests * 100.0;
    }
}

#endif // PERFORMANCE_OPTIMIZER_MQH