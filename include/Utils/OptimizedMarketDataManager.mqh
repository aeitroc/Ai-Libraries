//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                  OptimizedMarketDataManager.mqh |
//|                     Optimized Market Data Collection & Caching  |
//+------------------------------------------------------------------+

#ifndef OPTIMIZED_MARKET_DATA_MANAGER_MQH
#define OPTIMIZED_MARKET_DATA_MANAGER_MQH

#include "PerformanceOptimizer.mqh"
#include "MarketDataCollector.mqh"

//--- Optimized market data structure
struct OptimizedMarketSnapshot
{
    string symbol;
    datetime timestamp;
    string cacheKey;
    bool fromCache;
    
    // Lightweight price data
    double bid;
    double ask;
    double spread;
    
    // Cached indicator values
    double cachedATR;
    double cachedRSI;
    double cachedMACD;
    datetime indicatorTimestamp;
    
    // Memory-efficient timeframe data
    TimeframeData* timeframeData; // Pointer to reused memory
    int activeTimeframes;
};

//+------------------------------------------------------------------+
//| Optimized Market Data Manager Class                             |
//+------------------------------------------------------------------+
class OptimizedMarketDataManager : public CObject
{
private:
    PerformanceOptimizer* m_optimizer;
    MarketDataCollector* m_collector;
    
    // Data caching
    string m_lastSymbol;
    datetime m_lastDataUpdate;
    int m_dataUpdateInterval; // seconds
    
    // Memory management
    TimeframeData m_timeframeBuffer[4]; // Reusable buffer for M5, M15, H1, H4
    double m_priceBuffer[];
    int m_indicatorBuffer[];
    
    // Performance tracking
    int m_cacheHits;
    int m_cacheMisses;
    int m_dataRequests;
    
    // Optimization settings
    bool m_enableCaching;
    bool m_enableMemoryOptimization;
    int m_maxCacheAge; // seconds
    
public:
    OptimizedMarketDataManager();
    ~OptimizedMarketDataManager();
    
    // Initialization
    bool Initialize(PerformanceOptimizer* optimizer, MarketDataCollector* collector);
    void Deinitialize();
    
    // Optimized data collection
    bool GetOptimizedMarketSnapshot(OptimizedMarketSnapshot& snapshot, string symbol = "");
    bool GetCachedIndicatorValue(string symbol, ENUM_TIMEFRAMES timeframe, string indicator, double& value);
    bool UpdateIndicatorCache(string symbol, ENUM_TIMEFRAMES timeframe, string indicator, double value);
    
    // Memory optimization
    bool PreallocateBuffers(int size);
    void OptimizeMemoryUsage();
    void CleanupUnusedData();
    
    // Cache management
    void InvalidateSymbolCache(string symbol);
    void InvalidateTimeframeCache(string symbol, ENUM_TIMEFRAMES timeframe);
    void ClearAllCache();
    
    // Performance monitoring
    double GetCacheEfficiency();
    string GetOptimizationReport();
    void ResetPerformanceCounters();
    
    // Settings
    void SetCachingEnabled(bool enabled) { m_enableCaching = enabled; }
    void SetMemoryOptimizationEnabled(bool enabled) { m_enableMemoryOptimization = enabled; }
    void SetMaxCacheAge(int seconds) { m_maxCacheAge = seconds; }
    void SetDataUpdateInterval(int seconds) { m_dataUpdateInterval = seconds; }
    
private:
    // Internal optimization methods
    string GenerateCacheKey(string symbol, ENUM_TIMEFRAMES timeframe, string dataType);
    bool IsDataFresh(datetime timestamp, int maxAgeSeconds);
    void UpdatePerformanceCounters(bool cacheHit);
    bool ShouldUpdateData(string symbol);
    
    // Memory management helpers
    TimeframeData* GetTimeframeBuffer(int index);
    void ReleaseTimeframeBuffer(int index);
    bool OptimizeTimeframeData(TimeframeData& data);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
OptimizedMarketDataManager::OptimizedMarketDataManager()
{
    m_optimizer = NULL;
    m_collector = NULL;
    
    m_lastSymbol = "";
    m_lastDataUpdate = 0;
    m_dataUpdateInterval = 5; // 5 seconds default
    
    m_cacheHits = 0;
    m_cacheMisses = 0;
    m_dataRequests = 0;
    
    m_enableCaching = true;
    m_enableMemoryOptimization = true;
    m_maxCacheAge = 60; // 1 minute default
    
    // Initialize timeframe buffer
    ArrayInitialize(m_timeframeBuffer, {});
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
OptimizedMarketDataManager::~OptimizedMarketDataManager()
{
    Deinitialize();
}

//+------------------------------------------------------------------+
//| Initialize optimized market data manager                        |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::Initialize(PerformanceOptimizer* optimizer, MarketDataCollector* collector)
{
    if(optimizer == NULL || collector == NULL)
    {
        Print("OptimizedMarketDataManager: Invalid optimizer or collector pointer");
        return false;
    }
    
    m_optimizer = optimizer;
    m_collector = collector;
    
    // Preallocate buffers
    if(!PreallocateBuffers(1000))
    {
        Print("OptimizedMarketDataManager: Failed to preallocate buffers");
        return false;
    }
    
    Print("OptimizedMarketDataManager: Initialized successfully");
    return true;
}

//+------------------------------------------------------------------+
//| Deinitialize and cleanup                                         |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::Deinitialize()
{
    CleanupUnusedData();
    ArrayFree(m_priceBuffer);
    ArrayFree(m_indicatorBuffer);
    
    Print("OptimizedMarketDataManager: Cache efficiency: ", 
          DoubleToString(GetCacheEfficiency(), 2), "%");
}

//+------------------------------------------------------------------+
//| Get optimized market snapshot with caching                      |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::GetOptimizedMarketSnapshot(OptimizedMarketSnapshot& snapshot, string symbol = "")
{
    if(symbol == "")
        symbol = Symbol();
    
    m_dataRequests++;
    
    // Generate cache key
    string cacheKey = GenerateCacheKey(symbol, PERIOD_CURRENT, "snapshot");
    snapshot.cacheKey = cacheKey;
    snapshot.symbol = symbol;
    snapshot.timestamp = TimeCurrent();
    snapshot.fromCache = false;
    
    // Check if we should update data
    if(!ShouldUpdateData(symbol))
    {
        // Try to get from cache
        if(m_enableCaching && m_optimizer != NULL)
        {
            string cachedData = m_optimizer.CacheGet(cacheKey);
            if(cachedData != "")
            {
                // Parse cached data (simplified - in real implementation would use proper serialization)
                snapshot.fromCache = true;
                UpdatePerformanceCounters(true);
                return true;
            }
        }
    }
    
    // Get fresh data
    snapshot.bid = SymbolInfoDouble(symbol, SYMBOL_BID);
    snapshot.ask = SymbolInfoDouble(symbol, SYMBOL_ASK);
    snapshot.spread = snapshot.ask - snapshot.bid;
    
    // Get cached indicators if available
    GetCachedIndicatorValue(symbol, PERIOD_M15, "ATR", snapshot.cachedATR);
    GetCachedIndicatorValue(symbol, PERIOD_M15, "RSI", snapshot.cachedRSI);
    GetCachedIndicatorValue(symbol, PERIOD_M15, "MACD", snapshot.cachedMACD);
    
    // Cache the snapshot if caching is enabled
    if(m_enableCaching && m_optimizer != NULL)
    {
        string dataToCache = DoubleToString(snapshot.bid, 5) + ";" + 
                           DoubleToString(snapshot.ask, 5) + ";" + 
                           DoubleToString(snapshot.spread, 5);
        m_optimizer.CacheSet(cacheKey, dataToCache, m_maxCacheAge);
    }
    
    m_lastSymbol = symbol;
    m_lastDataUpdate = TimeCurrent();
    UpdatePerformanceCounters(false);
    
    return true;
}

//+------------------------------------------------------------------+
//| Get cached indicator value                                       |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::GetCachedIndicatorValue(string symbol, ENUM_TIMEFRAMES timeframe, string indicator, double& value)
{
    if(!m_enableCaching || m_optimizer == NULL)
        return false;
    
    string cacheKey = GenerateCacheKey(symbol, timeframe, indicator);
    string cachedValue = m_optimizer.CacheGet(cacheKey);
    
    if(cachedValue != "")
    {
        value = StringToDouble(cachedValue);
        return true;
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Update indicator cache                                           |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::UpdateIndicatorCache(string symbol, ENUM_TIMEFRAMES timeframe, string indicator, double value)
{
    if(!m_enableCaching || m_optimizer == NULL)
        return false;
    
    string cacheKey = GenerateCacheKey(symbol, timeframe, indicator);
    return m_optimizer.CacheSet(cacheKey, DoubleToString(value, 6), m_maxCacheAge);
}

//+------------------------------------------------------------------+
//| Preallocate memory buffers                                       |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::PreallocateBuffers(int size)
{
    if(ArrayResize(m_priceBuffer, size) < 0)
        return false;
    if(ArrayResize(m_indicatorBuffer, size) < 0)
        return false;
    
    ArrayInitialize(m_priceBuffer, 0.0);
    ArrayInitialize(m_indicatorBuffer, 0);
    
    return true;
}

//+------------------------------------------------------------------+
//| Optimize memory usage                                            |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::OptimizeMemoryUsage()
{
    if(!m_enableMemoryOptimization)
        return;
    
    // Reset unused buffer areas
    ArrayInitialize(m_priceBuffer, 0.0);
    ArrayInitialize(m_indicatorBuffer, 0);
    
    // Optimize timeframe data
    for(int i = 0; i < 4; i++)
    {
        OptimizeTimeframeData(m_timeframeBuffer[i]);
    }
}

//+------------------------------------------------------------------+
//| Cleanup unused data                                              |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::CleanupUnusedData()
{
    // Clear old cache entries
    if(m_optimizer != NULL)
    {
        m_optimizer.CacheCleanup();
    }
    
    // Reset buffers
    ArrayInitialize(m_priceBuffer, 0.0);
    ArrayInitialize(m_indicatorBuffer, 0);
    ArrayInitialize(m_timeframeBuffer, {});
}//+----
--------------------------------------------------------------+
//| Cache Management Methods                                         |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Invalidate symbol cache                                          |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::InvalidateSymbolCache(string symbol)
{
    if(m_optimizer == NULL)
        return;
    
    // Invalidate all cache entries for this symbol
    string patterns[] = {"snapshot", "ATR", "RSI", "MACD", "EMA"};
    ENUM_TIMEFRAMES timeframes[] = {PERIOD_M5, PERIOD_M15, PERIOD_H1, PERIOD_H4};
    
    for(int i = 0; i < ArraySize(patterns); i++)
    {
        for(int j = 0; j < ArraySize(timeframes); j++)
        {
            string cacheKey = GenerateCacheKey(symbol, timeframes[j], patterns[i]);
            m_optimizer.CacheInvalidate(cacheKey);
        }
    }
}

//+------------------------------------------------------------------+
//| Invalidate timeframe cache                                       |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::InvalidateTimeframeCache(string symbol, ENUM_TIMEFRAMES timeframe)
{
    if(m_optimizer == NULL)
        return;
    
    string patterns[] = {"snapshot", "ATR", "RSI", "MACD", "EMA"};
    
    for(int i = 0; i < ArraySize(patterns); i++)
    {
        string cacheKey = GenerateCacheKey(symbol, timeframe, patterns[i]);
        m_optimizer.CacheInvalidate(cacheKey);
    }
}

//+------------------------------------------------------------------+
//| Clear all cache                                                  |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::ClearAllCache()
{
    if(m_optimizer != NULL)
    {
        m_optimizer.CacheClear();
    }
}

//+------------------------------------------------------------------+
//| Performance Monitoring Methods                                   |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Get cache efficiency percentage                                  |
//+------------------------------------------------------------------+
double OptimizedMarketDataManager::GetCacheEfficiency()
{
    if(m_dataRequests == 0)
        return 0.0;
    
    return (double)m_cacheHits / m_dataRequests * 100.0;
}

//+------------------------------------------------------------------+
//| Get optimization report                                          |
//+------------------------------------------------------------------+
string OptimizedMarketDataManager::GetOptimizationReport()
{
    string report = "=== Optimized Market Data Manager Report ===\n";
    report += "Performance Statistics:\n";
    report += "  - Total Data Requests: " + IntegerToString(m_dataRequests) + "\n";
    report += "  - Cache Hits: " + IntegerToString(m_cacheHits) + "\n";
    report += "  - Cache Misses: " + IntegerToString(m_cacheMisses) + "\n";
    report += "  - Cache Efficiency: " + DoubleToString(GetCacheEfficiency(), 2) + "%\n";
    
    report += "\nConfiguration:\n";
    report += "  - Caching Enabled: " + (m_enableCaching ? "Yes" : "No") + "\n";
    report += "  - Memory Optimization: " + (m_enableMemoryOptimization ? "Yes" : "No") + "\n";
    report += "  - Max Cache Age: " + IntegerToString(m_maxCacheAge) + " seconds\n";
    report += "  - Data Update Interval: " + IntegerToString(m_dataUpdateInterval) + " seconds\n";
    
    report += "\nMemory Usage:\n";
    report += "  - Price Buffer Size: " + IntegerToString(ArraySize(m_priceBuffer)) + "\n";
    report += "  - Indicator Buffer Size: " + IntegerToString(ArraySize(m_indicatorBuffer)) + "\n";
    report += "  - Last Symbol: " + m_lastSymbol + "\n";
    report += "  - Last Update: " + TimeToString(m_lastDataUpdate) + "\n";
    
    return report;
}

//+------------------------------------------------------------------+
//| Reset performance counters                                       |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::ResetPerformanceCounters()
{
    m_cacheHits = 0;
    m_cacheMisses = 0;
    m_dataRequests = 0;
}

//+------------------------------------------------------------------+
//| Private Helper Methods                                           |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Generate cache key                                               |
//+------------------------------------------------------------------+
string OptimizedMarketDataManager::GenerateCacheKey(string symbol, ENUM_TIMEFRAMES timeframe, string dataType)
{
    return symbol + "_" + IntegerToString(timeframe) + "_" + dataType;
}

//+------------------------------------------------------------------+
//| Check if data is fresh                                           |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::IsDataFresh(datetime timestamp, int maxAgeSeconds)
{
    return (TimeCurrent() - timestamp) <= maxAgeSeconds;
}

//+------------------------------------------------------------------+
//| Update performance counters                                      |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::UpdatePerformanceCounters(bool cacheHit)
{
    if(cacheHit)
        m_cacheHits++;
    else
        m_cacheMisses++;
}

//+------------------------------------------------------------------+
//| Check if data should be updated                                  |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::ShouldUpdateData(string symbol)
{
    // Always update if symbol changed
    if(symbol != m_lastSymbol)
        return true;
    
    // Update if enough time has passed
    return (TimeCurrent() - m_lastDataUpdate) >= m_dataUpdateInterval;
}

//+------------------------------------------------------------------+
//| Get timeframe buffer                                             |
//+------------------------------------------------------------------+
TimeframeData* OptimizedMarketDataManager::GetTimeframeBuffer(int index)
{
    if(index < 0 || index >= 4)
        return NULL;
    
    return &m_timeframeBuffer[index];
}

//+------------------------------------------------------------------+
//| Release timeframe buffer                                         |
//+------------------------------------------------------------------+
void OptimizedMarketDataManager::ReleaseTimeframeBuffer(int index)
{
    if(index >= 0 && index < 4)
    {
        // Reset the buffer for reuse
        m_timeframeBuffer[index] = {};
    }
}

//+------------------------------------------------------------------+
//| Optimize timeframe data                                          |
//+------------------------------------------------------------------+
bool OptimizedMarketDataManager::OptimizeTimeframeData(TimeframeData& data)
{
    // Reset unused fields to save memory
    if(data.timeframe == PERIOD_CURRENT)
    {
        data.atr14 = 0.0;
        data.rsi14 = 0.0;
        data.macdMain = 0.0;
        data.macdSignal = 0.0;
        data.macdHistogram = 0.0;
        data.ema20 = 0.0;
        data.ema50 = 0.0;
        data.ema200 = 0.0;
        data.avgVolume20 = 0;
        data.volumeRatio = 0.0;
        data.volumeInterpretation = "";
        data.candleType = "";
        data.bodySize = 0.0;
        data.wickSize = 0.0;
        data.bodyWickRatio = 0.0;
        data.candleInterpretation = "";
        data.marketRegime = "";
        data.trendStrength = 0.0;
        data.trendDirection = "";
        return true;
    }
    
    return false;
}

#endif // OPTIMIZED_MARKET_DATA_MANAGER_MQH