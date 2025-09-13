//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                        MarketDataCollector.mqh |
//|                     Multi-Timeframe Market Data Collection      |
//+------------------------------------------------------------------+

#ifndef MARKET_DATA_COLLECTOR_MQH
#define MARKET_DATA_COLLECTOR_MQH

//--- Timeframe data structure
struct TimeframeData
{
    ENUM_TIMEFRAMES timeframe;
    string timeframeName;
    
    // Price data
    double open;
    double high;
    double low;
    double close;
    long volume;
    datetime barTime;
    
    // Technical indicators
    double atr14;
    double rsi14;
    double macdMain;
    double macdSignal;
    double macdHistogram;
    double ema20;
    double ema50;
    double ema200;
    
    // Volume analysis
    long avgVolume20;
    double volumeRatio;
    string volumeInterpretation;
    
    // Candle analysis
    string candleType;
    double bodySize;
    double wickSize;
    double bodyWickRatio;
    string candleInterpretation;
    
    // Market regime
    string marketRegime;
    double trendStrength;
    string trendDirection;
};

//--- Market snapshot structure
struct MarketSnapshot
{
    string symbol;
    datetime timestamp;
    string closedTimeframes;
    
    // Current market state
    double currentBid;
    double currentAsk;
    double spread;
    double spreadPercent;
    
    // Multi-timeframe data
    TimeframeData m5Data;
    TimeframeData m15Data;
    TimeframeData h1Data;
    TimeframeData h4Data;
    
    // Market structure levels
    double h4Support;
    double h4Resistance;
    double h1Support;
    double h1Resistance;
    double m15Support;
    double m15Resistance;
    
    // Account state
    double balance;
    double equity;
    double marginLevel;
    int openPositions;
    double currentPL;
    double freeMargin;
    
    // Market session info
    string currentSession;
    bool isHighLiquidityTime;
    int minutesToSessionEnd;
    
    // News filter info
    bool newsFilterActive;
    int minutesToNextNews;
    string nextNewsEvent;
    string newsStatus;
};

//+------------------------------------------------------------------+
//| Market Data Collector Class                                     |
//+------------------------------------------------------------------+
class MarketDataCollector
{
private:
    string m_symbol;
    bool m_initialized;
    
    // Indicator handles
    int m_atrHandle_M5, m_atrHandle_M15, m_atrHandle_H1, m_atrHandle_H4;
    int m_rsiHandle_M5, m_rsiHandle_M15, m_rsiHandle_H1, m_rsiHandle_H4;
    int m_macdHandle_M5, m_macdHandle_M15, m_macdHandle_H1, m_macdHandle_H4;
    int m_ema20Handle_M5, m_ema20Handle_M15, m_ema20Handle_H1, m_ema20Handle_H4;
    int m_ema50Handle_M5, m_ema50Handle_M15, m_ema50Handle_H1, m_ema50Handle_H4;
    int m_ema200Handle_M5, m_ema200Handle_M15, m_ema200Handle_H1, m_ema200Handle_H4;
    
    // Data validation
    datetime m_lastDataUpdate;
    int m_dataValidationErrors;
    
public:
    MarketDataCollector();
    ~MarketDataCollector();
    
    // Initialization
    bool Initialize(string symbol);
    void Shutdown();
    
    // Main data collection
    bool CollectMarketSnapshot(MarketSnapshot &snapshot, string closedTimeframes);
    bool CollectTimeframeData(ENUM_TIMEFRAMES timeframe, TimeframeData &data);
    void SetNewsData(MarketSnapshot &snapshot, bool filterActive, int minutesToNews, string nextEvent, string status);
    
    // Technical indicators
    double GetATR(ENUM_TIMEFRAMES timeframe, int period);
    double GetRSI(ENUM_TIMEFRAMES timeframe, int period);
    bool GetMACD(ENUM_TIMEFRAMES timeframe, int fastPeriod, int slowPeriod, int signalPeriod, 
                 double &main, double &signal, double &histogram);
    double GetEMA(ENUM_TIMEFRAMES timeframe, int period);
    
    // Market structure analysis
    double GetSupportLevel(ENUM_TIMEFRAMES timeframe, int lookback = 20);
    double GetResistanceLevel(ENUM_TIMEFRAMES timeframe, int lookback = 20);
    bool GetSupportResistanceLevels(ENUM_TIMEFRAMES timeframe, double &support, double &resistance);
    
    // Volume analysis
    long GetAverageVolume(ENUM_TIMEFRAMES timeframe, int period);
    double GetVolumeRatio(ENUM_TIMEFRAMES timeframe, int period);
    string InterpretVolume(long currentVolume, long averageVolume);
    
    // Candle analysis
    string GetCandleType(ENUM_TIMEFRAMES timeframe, int shift = 1);
    double GetBodyToWickRatio(ENUM_TIMEFRAMES timeframe, int shift = 1);
    string InterpretCandle(string candleType, double bodyWickRatio);
    
    // Market regime analysis
    string GetMarketRegime(ENUM_TIMEFRAMES timeframe);
    double GetTrendStrength(ENUM_TIMEFRAMES timeframe);
    string GetTrendDirection(ENUM_TIMEFRAMES timeframe);
    
    // Session analysis
    string GetCurrentSession();
    bool IsHighLiquidityTime();
    int GetMinutesToSessionEnd();
    
    // Utility methods
    bool IsInitialized();
    string GetSymbol();
    datetime GetLastDataUpdate();
    int GetDataValidationErrors();
    
private:
    bool InitializeIndicators();
    void CleanupIndicators();
    bool ValidateTimeframeData(TimeframeData &data);
    string TimeframeToString(ENUM_TIMEFRAMES timeframe);
    double NormalizePriceToPoints(double price);
    bool IsMarketOpen();
    double CalculateSpreadPercent(double bid, double ask);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
MarketDataCollector::MarketDataCollector()
{
    m_symbol = "";
    m_initialized = false;
    m_lastDataUpdate = 0;
    m_dataValidationErrors = 0;
    
    // Initialize indicator handles to invalid
    m_atrHandle_M5 = m_atrHandle_M15 = m_atrHandle_H1 = m_atrHandle_H4 = INVALID_HANDLE;
    m_rsiHandle_M5 = m_rsiHandle_M15 = m_rsiHandle_H1 = m_rsiHandle_H4 = INVALID_HANDLE;
    m_macdHandle_M5 = m_macdHandle_M15 = m_macdHandle_H1 = m_macdHandle_H4 = INVALID_HANDLE;
    m_ema20Handle_M5 = m_ema20Handle_M15 = m_ema20Handle_H1 = m_ema20Handle_H4 = INVALID_HANDLE;
    m_ema50Handle_M5 = m_ema50Handle_M15 = m_ema50Handle_H1 = m_ema50Handle_H4 = INVALID_HANDLE;
    m_ema200Handle_M5 = m_ema200Handle_M15 = m_ema200Handle_H1 = m_ema200Handle_H4 = INVALID_HANDLE;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
MarketDataCollector::~MarketDataCollector()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize market data collector                                 |
//+------------------------------------------------------------------+
bool MarketDataCollector::Initialize(string symbol)
{
    if(StringLen(symbol) == 0)
    {
        Print("ERROR: MarketDataCollector - Symbol cannot be empty");
        return false;
    }
    
    m_symbol = symbol;
    
    // Initialize indicators
    if(!InitializeIndicators())
    {
        Print("ERROR: Failed to initialize indicators for ", m_symbol);
        return false;
    }
    
    m_initialized = true;
    m_lastDataUpdate = TimeCurrent();
    
    Print("✓ MarketDataCollector initialized for symbol: ", m_symbol);
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown market data collector                                   |
//+------------------------------------------------------------------+
void MarketDataCollector::Shutdown()
{
    if(!m_initialized) return;
    
    CleanupIndicators();
    
    Print("MarketDataCollector shutdown for symbol: ", m_symbol);
    Print("Data validation errors during session: ", m_dataValidationErrors);
    
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Collect complete market snapshot                                 |
//+------------------------------------------------------------------+
bool MarketDataCollector::CollectMarketSnapshot(MarketSnapshot &snapshot, string closedTimeframes)
{
    if(!m_initialized)
    {
        Print("ERROR: MarketDataCollector not initialized");
        return false;
    }
    
    // Basic market info
    snapshot.symbol = m_symbol;
    snapshot.timestamp = TimeCurrent();
    snapshot.closedTimeframes = closedTimeframes;
    
    // Current market state
    snapshot.currentBid = SymbolInfoDouble(m_symbol, SYMBOL_BID);
    snapshot.currentAsk = SymbolInfoDouble(m_symbol, SYMBOL_ASK);
    snapshot.spread = snapshot.currentAsk - snapshot.currentBid;
    snapshot.spreadPercent = CalculateSpreadPercent(snapshot.currentBid, snapshot.currentAsk);
    
    // Collect timeframe data
    if(!CollectTimeframeData(PERIOD_M5, snapshot.m5Data))
    {
        Print("WARNING: Failed to collect M5 data");
        m_dataValidationErrors++;
    }
    
    if(!CollectTimeframeData(PERIOD_M15, snapshot.m15Data))
    {
        Print("WARNING: Failed to collect M15 data");
        m_dataValidationErrors++;
    }
    
    if(!CollectTimeframeData(PERIOD_H1, snapshot.h1Data))
    {
        Print("WARNING: Failed to collect H1 data");
        m_dataValidationErrors++;
    }
    
    if(!CollectTimeframeData(PERIOD_H4, snapshot.h4Data))
    {
        Print("WARNING: Failed to collect H4 data");
        m_dataValidationErrors++;
    }
    
    // Market structure levels
    GetSupportResistanceLevels(PERIOD_H4, snapshot.h4Support, snapshot.h4Resistance);
    GetSupportResistanceLevels(PERIOD_H1, snapshot.h1Support, snapshot.h1Resistance);
    GetSupportResistanceLevels(PERIOD_M15, snapshot.m15Support, snapshot.m15Resistance);
    
    // Account state
    snapshot.balance = AccountInfoDouble(ACCOUNT_BALANCE);
    snapshot.equity = AccountInfoDouble(ACCOUNT_EQUITY);
    snapshot.marginLevel = AccountInfoDouble(ACCOUNT_MARGIN_LEVEL);
    snapshot.openPositions = PositionsTotal();
    snapshot.freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
    
    // Calculate current P&L
    snapshot.currentPL = 0;
    for(int i = 0; i < snapshot.openPositions; i++)
    {
        if(PositionGetTicket(i) > 0)
            snapshot.currentPL += PositionGetDouble(POSITION_PROFIT);
    }
    
    // Session info
    snapshot.currentSession = GetCurrentSession();
    snapshot.isHighLiquidityTime = IsHighLiquidityTime();
    snapshot.minutesToSessionEnd = GetMinutesToSessionEnd();
    
    // Initialize news data (will be populated by caller if news filter is available)
    snapshot.newsFilterActive = false;
    snapshot.minutesToNextNews = -1;
    snapshot.nextNewsEvent = "No news filter";
    snapshot.newsStatus = "News filter disabled";
    
    m_lastDataUpdate = TimeCurrent();
    
    return true;
}

//+------------------------------------------------------------------+
//| Collect data for specific timeframe                             |
//+------------------------------------------------------------------+
bool MarketDataCollector::CollectTimeframeData(ENUM_TIMEFRAMES timeframe, TimeframeData &data)
{
    data.timeframe = timeframe;
    data.timeframeName = TimeframeToString(timeframe);
    
    // Basic OHLCV data
    data.open = iOpen(m_symbol, timeframe, 1);
    data.high = iHigh(m_symbol, timeframe, 1);
    data.low = iLow(m_symbol, timeframe, 1);
    data.close = iClose(m_symbol, timeframe, 1);
    data.volume = iVolume(m_symbol, timeframe, 1);
    data.barTime = iTime(m_symbol, timeframe, 1);
    
    // Technical indicators
    data.atr14 = GetATR(timeframe, 14);
    data.rsi14 = GetRSI(timeframe, 14);
    GetMACD(timeframe, 12, 26, 9, data.macdMain, data.macdSignal, data.macdHistogram);
    data.ema20 = GetEMA(timeframe, 20);
    data.ema50 = GetEMA(timeframe, 50);
    data.ema200 = GetEMA(timeframe, 200);
    
    // Volume analysis
    data.avgVolume20 = GetAverageVolume(timeframe, 20);
    data.volumeRatio = GetVolumeRatio(timeframe, 20);
    data.volumeInterpretation = InterpretVolume(data.volume, data.avgVolume20);
    
    // Candle analysis
    data.candleType = GetCandleType(timeframe, 1);
    data.bodySize = MathAbs(data.close - data.open);
    data.wickSize = (data.high - MathMax(data.open, data.close)) + (MathMin(data.open, data.close) - data.low);
    data.bodyWickRatio = GetBodyToWickRatio(timeframe, 1);
    data.candleInterpretation = InterpretCandle(data.candleType, data.bodyWickRatio);
    
    // Market regime
    data.marketRegime = GetMarketRegime(timeframe);
    data.trendStrength = GetTrendStrength(timeframe);
    data.trendDirection = GetTrendDirection(timeframe);
    
    return ValidateTimeframeData(data);
}

//+------------------------------------------------------------------+
//| Get ATR for timeframe                                            |
//+------------------------------------------------------------------+
double MarketDataCollector::GetATR(ENUM_TIMEFRAMES timeframe, int period)
{
    int handle = INVALID_HANDLE;
    
    switch(timeframe)
    {
        case PERIOD_M5: handle = m_atrHandle_M5; break;
        case PERIOD_M15: handle = m_atrHandle_M15; break;
        case PERIOD_H1: handle = m_atrHandle_H1; break;
        case PERIOD_H4: handle = m_atrHandle_H4; break;
        default: return 0.0;
    }
    
    if(handle == INVALID_HANDLE) return 0.0;
    
    double atrBuffer[1];
    if(CopyBuffer(handle, 0, 1, 1, atrBuffer) <= 0)
        return 0.0;
    
    return atrBuffer[0];
}

//+------------------------------------------------------------------+
//| Get RSI for timeframe                                            |
//+------------------------------------------------------------------+
double MarketDataCollector::GetRSI(ENUM_TIMEFRAMES timeframe, int period)
{
    int handle = INVALID_HANDLE;
    
    switch(timeframe)
    {
        case PERIOD_M5: handle = m_rsiHandle_M5; break;
        case PERIOD_M15: handle = m_rsiHandle_M15; break;
        case PERIOD_H1: handle = m_rsiHandle_H1; break;
        case PERIOD_H4: handle = m_rsiHandle_H4; break;
        default: return 50.0;
    }
    
    if(handle == INVALID_HANDLE) return 50.0;
    
    double rsiBuffer[1];
    if(CopyBuffer(handle, 0, 1, 1, rsiBuffer) <= 0)
        return 50.0;
    
    return rsiBuffer[0];
}

//+------------------------------------------------------------------+
//| Get MACD for timeframe                                           |
//+------------------------------------------------------------------+
bool MarketDataCollector::GetMACD(ENUM_TIMEFRAMES timeframe, int fastPeriod, int slowPeriod, int signalPeriod, 
                                  double &main, double &signal, double &histogram)
{
    int handle = INVALID_HANDLE;
    
    switch(timeframe)
    {
        case PERIOD_M5: handle = m_macdHandle_M5; break;
        case PERIOD_M15: handle = m_macdHandle_M15; break;
        case PERIOD_H1: handle = m_macdHandle_H1; break;
        case PERIOD_H4: handle = m_macdHandle_H4; break;
        default: 
            main = signal = histogram = 0.0;
            return false;
    }
    
    if(handle == INVALID_HANDLE)
    {
        main = signal = histogram = 0.0;
        return false;
    }
    
    double mainBuffer[1], signalBuffer[1];
    
    if(CopyBuffer(handle, 0, 1, 1, mainBuffer) <= 0 || 
       CopyBuffer(handle, 1, 1, 1, signalBuffer) <= 0)
    {
        main = signal = histogram = 0.0;
        return false;
    }
    
    main = mainBuffer[0];
    signal = signalBuffer[0];
    histogram = main - signal;
    
    return true;
}

//+------------------------------------------------------------------+
//| Get EMA for timeframe                                            |
//+------------------------------------------------------------------+
double MarketDataCollector::GetEMA(ENUM_TIMEFRAMES timeframe, int period)
{
    int handle = INVALID_HANDLE;
    
    if(period == 20)
    {
        switch(timeframe)
        {
            case PERIOD_M5: handle = m_ema20Handle_M5; break;
            case PERIOD_M15: handle = m_ema20Handle_M15; break;
            case PERIOD_H1: handle = m_ema20Handle_H1; break;
            case PERIOD_H4: handle = m_ema20Handle_H4; break;
        }
    }
    else if(period == 50)
    {
        switch(timeframe)
        {
            case PERIOD_M5: handle = m_ema50Handle_M5; break;
            case PERIOD_M15: handle = m_ema50Handle_M15; break;
            case PERIOD_H1: handle = m_ema50Handle_H1; break;
            case PERIOD_H4: handle = m_ema50Handle_H4; break;
        }
    }
    else if(period == 200)
    {
        switch(timeframe)
        {
            case PERIOD_M5: handle = m_ema200Handle_M5; break;
            case PERIOD_M15: handle = m_ema200Handle_M15; break;
            case PERIOD_H1: handle = m_ema200Handle_H1; break;
            case PERIOD_H4: handle = m_ema200Handle_H4; break;
        }
    }
    
    if(handle == INVALID_HANDLE) return 0.0;
    
    double emaBuffer[1];
    if(CopyBuffer(handle, 0, 1, 1, emaBuffer) <= 0)
        return 0.0;
    
    return emaBuffer[0];
}

//+------------------------------------------------------------------+
//| Get support and resistance levels                               |
//+------------------------------------------------------------------+
bool MarketDataCollector::GetSupportResistanceLevels(ENUM_TIMEFRAMES timeframe, double &support, double &resistance)
{
    int lookback = 20;
    double highs[], lows[];
    
    if(CopyHigh(m_symbol, timeframe, 1, lookback, highs) <= 0 ||
       CopyLow(m_symbol, timeframe, 1, lookback, lows) <= 0)
    {
        support = resistance = 0.0;
        return false;
    }
    
    // Find highest high and lowest low
    resistance = highs[ArrayMaximum(highs)];
    support = lows[ArrayMinimum(lows)];
    
    return true;
}

//+------------------------------------------------------------------+
//| Get average volume                                               |
//+------------------------------------------------------------------+
long MarketDataCollector::GetAverageVolume(ENUM_TIMEFRAMES timeframe, int period)
{
    long volumes[];
    
    if(CopyTickVolume(m_symbol, timeframe, 1, period, volumes) <= 0)
        return 0;
    
    long total = 0;
    for(int i = 0; i < ArraySize(volumes); i++)
        total += volumes[i];
    
    return total / ArraySize(volumes);
}

//+------------------------------------------------------------------+
//| Get volume ratio                                                 |
//+------------------------------------------------------------------+
double MarketDataCollector::GetVolumeRatio(ENUM_TIMEFRAMES timeframe, int period)
{
    long currentVolume = iVolume(m_symbol, timeframe, 1);
    long avgVolume = GetAverageVolume(timeframe, period);
    
    if(avgVolume == 0) return 1.0;
    
    return (double)currentVolume / avgVolume;
}

//+------------------------------------------------------------------+
//| Interpret volume                                                 |
//+------------------------------------------------------------------+
string MarketDataCollector::InterpretVolume(long currentVolume, long averageVolume)
{
    if(averageVolume == 0) return "Unknown";
    
    double ratio = (double)currentVolume / averageVolume;
    
    if(ratio >= 2.0) return "Very High";
    else if(ratio >= 1.5) return "High";
    else if(ratio >= 0.8) return "Normal";
    else if(ratio >= 0.5) return "Low";
    else return "Very Low";
}

//+------------------------------------------------------------------+
//| Get candle type                                                  |
//+------------------------------------------------------------------+
string MarketDataCollector::GetCandleType(ENUM_TIMEFRAMES timeframe, int shift = 1)
{
    double open = iOpen(m_symbol, timeframe, shift);
    double high = iHigh(m_symbol, timeframe, shift);
    double low = iLow(m_symbol, timeframe, shift);
    double close = iClose(m_symbol, timeframe, shift);
    
    double bodySize = MathAbs(close - open);
    double totalRange = high - low;
    
    if(totalRange == 0) return "Doji";
    
    double bodyPercent = bodySize / totalRange;
    
    if(bodyPercent < 0.1) return "Doji";
    else if(close > open)
    {
        if(bodyPercent > 0.7) return "Strong Bullish";
        else if(bodyPercent > 0.4) return "Bullish";
        else return "Weak Bullish";
    }
    else
    {
        if(bodyPercent > 0.7) return "Strong Bearish";
        else if(bodyPercent > 0.4) return "Bearish";
        else return "Weak Bearish";
    }
}

//+------------------------------------------------------------------+
//| Get body to wick ratio                                           |
//+------------------------------------------------------------------+
double MarketDataCollector::GetBodyToWickRatio(ENUM_TIMEFRAMES timeframe, int shift = 1)
{
    double open = iOpen(m_symbol, timeframe, shift);
    double high = iHigh(m_symbol, timeframe, shift);
    double low = iLow(m_symbol, timeframe, shift);
    double close = iClose(m_symbol, timeframe, shift);
    
    double bodySize = MathAbs(close - open);
    double upperWick = high - MathMax(open, close);
    double lowerWick = MathMin(open, close) - low;
    double totalWick = upperWick + lowerWick;
    
    if(totalWick == 0) return 999.0; // Very high ratio for no wicks
    
    return bodySize / totalWick;
}

//+------------------------------------------------------------------+
//| Interpret candle                                                 |
//+------------------------------------------------------------------+
string MarketDataCollector::InterpretCandle(string candleType, double bodyWickRatio)
{
    if(candleType == "Doji") return "Indecision";
    
    if(bodyWickRatio > 3.0) return "Strong Momentum";
    else if(bodyWickRatio > 1.5) return "Good Momentum";
    else if(bodyWickRatio > 0.5) return "Moderate Momentum";
    else return "Weak Momentum";
}

//+------------------------------------------------------------------+
//| Get market regime                                                |
//+------------------------------------------------------------------+
string MarketDataCollector::GetMarketRegime(ENUM_TIMEFRAMES timeframe)
{
    double atr = GetATR(timeframe, 14);
    double ema20 = GetEMA(timeframe, 20);
    double ema50 = GetEMA(timeframe, 50);
    double currentPrice = iClose(m_symbol, timeframe, 1);
    
    // Trend determination
    bool uptrend = (ema20 > ema50) && (currentPrice > ema20);
    bool downtrend = (ema20 < ema50) && (currentPrice < ema20);
    
    // Volatility determination
    double avgATR = atr; // Simplified - could calculate average ATR over period
    bool highVolatility = atr > avgATR * 1.5;
    
    if(uptrend && highVolatility) return "Strong Uptrend";
    else if(uptrend) return "Uptrend";
    else if(downtrend && highVolatility) return "Strong Downtrend";
    else if(downtrend) return "Downtrend";
    else if(highVolatility) return "Volatile Range";
    else return "Range";
}

//+------------------------------------------------------------------+
//| Get trend strength                                               |
//+------------------------------------------------------------------+
double MarketDataCollector::GetTrendStrength(ENUM_TIMEFRAMES timeframe)
{
    double ema20 = GetEMA(timeframe, 20);
    double ema50 = GetEMA(timeframe, 50);
    
    if(ema50 == 0) return 0.0;
    
    return MathAbs(ema20 - ema50) / ema50 * 100.0;
}

//+------------------------------------------------------------------+
//| Get trend direction                                              |
//+------------------------------------------------------------------+
string MarketDataCollector::GetTrendDirection(ENUM_TIMEFRAMES timeframe)
{
    double ema20 = GetEMA(timeframe, 20);
    double ema50 = GetEMA(timeframe, 50);
    double currentPrice = iClose(m_symbol, timeframe, 1);
    
    if(ema20 > ema50 && currentPrice > ema20) return "Bullish";
    else if(ema20 < ema50 && currentPrice < ema20) return "Bearish";
    else return "Neutral";
}

//+------------------------------------------------------------------+
//| Get current trading session                                      |
//+------------------------------------------------------------------+
string MarketDataCollector::GetCurrentSession()
{
    datetime currentTime = TimeGMT();
    MqlDateTime dt;
    TimeToStruct(currentTime, dt);
    
    int hour = dt.hour;
    
    // London: 8:00-17:00 GMT
    if(hour >= 8 && hour < 17) return "London";
    // New York: 13:00-22:00 GMT (overlaps with London)
    else if(hour >= 13 && hour < 22) return "New York";
    // Asian: 23:00-8:00 GMT
    else return "Asian";
}

//+------------------------------------------------------------------+
//| Check if high liquidity time                                     |
//+------------------------------------------------------------------+
bool MarketDataCollector::IsHighLiquidityTime()
{
    datetime currentTime = TimeGMT();
    MqlDateTime dt;
    TimeToStruct(currentTime, dt);
    
    int hour = dt.hour;
    
    // High liquidity during London-NY overlap (13:00-17:00 GMT)
    return (hour >= 13 && hour < 17);
}

//+------------------------------------------------------------------+
//| Get minutes to session end                                       |
//+------------------------------------------------------------------+
int MarketDataCollector::GetMinutesToSessionEnd()
{
    datetime currentTime = TimeGMT();
    MqlDateTime dt;
    TimeToStruct(currentTime, dt);
    
    int hour = dt.hour;
    int minute = dt.min;
    
    if(hour >= 8 && hour < 17) // London session
        return (17 - hour - 1) * 60 + (60 - minute);
    else if(hour >= 13 && hour < 22) // New York session
        return (22 - hour - 1) * 60 + (60 - minute);
    else // Asian session
    {
        if(hour >= 23) return (32 - hour - 1) * 60 + (60 - minute); // Next day 8:00
        else return (8 - hour - 1) * 60 + (60 - minute);
    }
}

//+------------------------------------------------------------------+
//| Initialize all indicators                                        |
//+------------------------------------------------------------------+
bool MarketDataCollector::InitializeIndicators()
{
    // ATR indicators
    m_atrHandle_M5 = iATR(m_symbol, PERIOD_M5, 14);
    m_atrHandle_M15 = iATR(m_symbol, PERIOD_M15, 14);
    m_atrHandle_H1 = iATR(m_symbol, PERIOD_H1, 14);
    m_atrHandle_H4 = iATR(m_symbol, PERIOD_H4, 14);
    
    // RSI indicators with error handling and retry mechanism
    m_rsiHandle_M5 = iRSI(m_symbol, PERIOD_M5, 14, PRICE_CLOSE);
    if(m_rsiHandle_M5 == INVALID_HANDLE)
    {
        Print("WARNING: First RSI M5 creation failed, error: ", GetLastError(), " - retrying...");
        Sleep(500);
        m_rsiHandle_M5 = iRSI(m_symbol, PERIOD_M5, 14, PRICE_CLOSE);
    }
    
    m_rsiHandle_M15 = iRSI(m_symbol, PERIOD_M15, 14, PRICE_CLOSE);
    if(m_rsiHandle_M15 == INVALID_HANDLE)
    {
        Print("WARNING: First RSI M15 creation failed, error: ", GetLastError(), " - retrying...");
        Sleep(500);
        m_rsiHandle_M15 = iRSI(m_symbol, PERIOD_M15, 14, PRICE_CLOSE);
    }
    
    m_rsiHandle_H1 = iRSI(m_symbol, PERIOD_H1, 14, PRICE_CLOSE);
    if(m_rsiHandle_H1 == INVALID_HANDLE)
    {
        Print("WARNING: First RSI H1 creation failed, error: ", GetLastError(), " - retrying...");
        Sleep(500);
        m_rsiHandle_H1 = iRSI(m_symbol, PERIOD_H1, 14, PRICE_CLOSE);
    }
    
    m_rsiHandle_H4 = iRSI(m_symbol, PERIOD_H4, 14, PRICE_CLOSE);
    if(m_rsiHandle_H4 == INVALID_HANDLE)
    {
        Print("WARNING: First RSI H4 creation failed, error: ", GetLastError(), " - retrying...");
        Sleep(500);
        m_rsiHandle_H4 = iRSI(m_symbol, PERIOD_H4, 14, PRICE_CLOSE);
    }
    
    // MACD indicators
    m_macdHandle_M5 = iMACD(m_symbol, PERIOD_M5, 12, 26, 9, PRICE_CLOSE);
    m_macdHandle_M15 = iMACD(m_symbol, PERIOD_M15, 12, 26, 9, PRICE_CLOSE);
    m_macdHandle_H1 = iMACD(m_symbol, PERIOD_H1, 12, 26, 9, PRICE_CLOSE);
    m_macdHandle_H4 = iMACD(m_symbol, PERIOD_H4, 12, 26, 9, PRICE_CLOSE);
    
    // EMA 20 indicators
    m_ema20Handle_M5 = iMA(m_symbol, PERIOD_M5, 20, 0, MODE_EMA, PRICE_CLOSE);
    m_ema20Handle_M15 = iMA(m_symbol, PERIOD_M15, 20, 0, MODE_EMA, PRICE_CLOSE);
    m_ema20Handle_H1 = iMA(m_symbol, PERIOD_H1, 20, 0, MODE_EMA, PRICE_CLOSE);
    m_ema20Handle_H4 = iMA(m_symbol, PERIOD_H4, 20, 0, MODE_EMA, PRICE_CLOSE);
    
    // EMA 50 indicators
    m_ema50Handle_M5 = iMA(m_symbol, PERIOD_M5, 50, 0, MODE_EMA, PRICE_CLOSE);
    m_ema50Handle_M15 = iMA(m_symbol, PERIOD_M15, 50, 0, MODE_EMA, PRICE_CLOSE);
    m_ema50Handle_H1 = iMA(m_symbol, PERIOD_H1, 50, 0, MODE_EMA, PRICE_CLOSE);
    m_ema50Handle_H4 = iMA(m_symbol, PERIOD_H4, 50, 0, MODE_EMA, PRICE_CLOSE);
    
    // EMA 200 indicators
    m_ema200Handle_M5 = iMA(m_symbol, PERIOD_M5, 200, 0, MODE_EMA, PRICE_CLOSE);
    m_ema200Handle_M15 = iMA(m_symbol, PERIOD_M15, 200, 0, MODE_EMA, PRICE_CLOSE);
    m_ema200Handle_H1 = iMA(m_symbol, PERIOD_H1, 200, 0, MODE_EMA, PRICE_CLOSE);
    m_ema200Handle_H4 = iMA(m_symbol, PERIOD_H4, 200, 0, MODE_EMA, PRICE_CLOSE);
    
    // Check if all handles are valid
    bool allValid = true;
    
    if(m_atrHandle_M5 == INVALID_HANDLE || m_atrHandle_M15 == INVALID_HANDLE || 
       m_atrHandle_H1 == INVALID_HANDLE || m_atrHandle_H4 == INVALID_HANDLE)
    {
        Print("ERROR: Failed to create ATR indicators");
        allValid = false;
    }
    
    if(m_rsiHandle_M5 == INVALID_HANDLE || m_rsiHandle_M15 == INVALID_HANDLE || 
       m_rsiHandle_H1 == INVALID_HANDLE || m_rsiHandle_H4 == INVALID_HANDLE)
    {
        Print("ERROR: Failed to create RSI indicators after retry");
        Print("RSI M5 Handle: ", m_rsiHandle_M5 == INVALID_HANDLE ? "INVALID" : "VALID");
        Print("RSI M15 Handle: ", m_rsiHandle_M15 == INVALID_HANDLE ? "INVALID" : "VALID");  
        Print("RSI H1 Handle: ", m_rsiHandle_H1 == INVALID_HANDLE ? "INVALID" : "VALID");
        Print("RSI H4 Handle: ", m_rsiHandle_H4 == INVALID_HANDLE ? "INVALID" : "VALID");
        Print("Last Error: ", GetLastError());
        Print("WARNING: Continuing with RSI fallback values - trading functionality preserved");
        // Continue despite RSI failure - we can use fallback values
        // allValid = false;
    }
    
    if(m_macdHandle_M5 == INVALID_HANDLE || m_macdHandle_M15 == INVALID_HANDLE || 
       m_macdHandle_H1 == INVALID_HANDLE || m_macdHandle_H4 == INVALID_HANDLE)
    {
        Print("ERROR: Failed to create MACD indicators");
        allValid = false;
    }
    
    return allValid;
}

//+------------------------------------------------------------------+
//| Cleanup all indicators                                           |
//+------------------------------------------------------------------+
void MarketDataCollector::CleanupIndicators()
{
    // Release ATR handles
    if(m_atrHandle_M5 != INVALID_HANDLE) IndicatorRelease(m_atrHandle_M5);
    if(m_atrHandle_M15 != INVALID_HANDLE) IndicatorRelease(m_atrHandle_M15);
    if(m_atrHandle_H1 != INVALID_HANDLE) IndicatorRelease(m_atrHandle_H1);
    if(m_atrHandle_H4 != INVALID_HANDLE) IndicatorRelease(m_atrHandle_H4);
    
    // Release RSI handles
    if(m_rsiHandle_M5 != INVALID_HANDLE) IndicatorRelease(m_rsiHandle_M5);
    if(m_rsiHandle_M15 != INVALID_HANDLE) IndicatorRelease(m_rsiHandle_M15);
    if(m_rsiHandle_H1 != INVALID_HANDLE) IndicatorRelease(m_rsiHandle_H1);
    if(m_rsiHandle_H4 != INVALID_HANDLE) IndicatorRelease(m_rsiHandle_H4);
    
    // Release MACD handles
    if(m_macdHandle_M5 != INVALID_HANDLE) IndicatorRelease(m_macdHandle_M5);
    if(m_macdHandle_M15 != INVALID_HANDLE) IndicatorRelease(m_macdHandle_M15);
    if(m_macdHandle_H1 != INVALID_HANDLE) IndicatorRelease(m_macdHandle_H1);
    if(m_macdHandle_H4 != INVALID_HANDLE) IndicatorRelease(m_macdHandle_H4);
    
    // Release EMA handles
    if(m_ema20Handle_M5 != INVALID_HANDLE) IndicatorRelease(m_ema20Handle_M5);
    if(m_ema20Handle_M15 != INVALID_HANDLE) IndicatorRelease(m_ema20Handle_M15);
    if(m_ema20Handle_H1 != INVALID_HANDLE) IndicatorRelease(m_ema20Handle_H1);
    if(m_ema20Handle_H4 != INVALID_HANDLE) IndicatorRelease(m_ema20Handle_H4);
    
    if(m_ema50Handle_M5 != INVALID_HANDLE) IndicatorRelease(m_ema50Handle_M5);
    if(m_ema50Handle_M15 != INVALID_HANDLE) IndicatorRelease(m_ema50Handle_M15);
    if(m_ema50Handle_H1 != INVALID_HANDLE) IndicatorRelease(m_ema50Handle_H1);
    if(m_ema50Handle_H4 != INVALID_HANDLE) IndicatorRelease(m_ema50Handle_H4);
    
    if(m_ema200Handle_M5 != INVALID_HANDLE) IndicatorRelease(m_ema200Handle_M5);
    if(m_ema200Handle_M15 != INVALID_HANDLE) IndicatorRelease(m_ema200Handle_M15);
    if(m_ema200Handle_H1 != INVALID_HANDLE) IndicatorRelease(m_ema200Handle_H1);
    if(m_ema200Handle_H4 != INVALID_HANDLE) IndicatorRelease(m_ema200Handle_H4);
}

//+------------------------------------------------------------------+
//| Validate timeframe data                                          |
//+------------------------------------------------------------------+
bool MarketDataCollector::ValidateTimeframeData(TimeframeData &data)
{
    // Check for invalid prices
    if(data.open <= 0 || data.high <= 0 || data.low <= 0 || data.close <= 0)
    {
        Print("ERROR: Invalid price data for ", data.timeframeName);
        return false;
    }
    
    // Check price relationships
    if(data.high < data.low || data.high < data.open || data.high < data.close ||
       data.low > data.open || data.low > data.close)
    {
        Print("ERROR: Invalid price relationships for ", data.timeframeName);
        return false;
    }
    
    // Check for reasonable indicator values
    if(data.rsi14 < 0 || data.rsi14 > 100)
    {
        Print("WARNING: Invalid RSI value for ", data.timeframeName, ": ", data.rsi14);
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Convert timeframe to string                                      |
//+------------------------------------------------------------------+
string MarketDataCollector::TimeframeToString(ENUM_TIMEFRAMES timeframe)
{
    switch(timeframe)
    {
        case PERIOD_M5: return "M5";
        case PERIOD_M15: return "M15";
        case PERIOD_H1: return "H1";
        case PERIOD_H4: return "H4";
        default: return "Unknown";
    }
}

//+------------------------------------------------------------------+
//| Calculate spread percentage                                      |
//+------------------------------------------------------------------+
double MarketDataCollector::CalculateSpreadPercent(double bid, double ask)
{
    if(bid <= 0) return 0.0;
    return ((ask - bid) / bid) * 100.0;
}

//+------------------------------------------------------------------+
//| Check if initialized                                             |
//+------------------------------------------------------------------+
bool MarketDataCollector::IsInitialized()
{
    return m_initialized;
}

//+------------------------------------------------------------------+
//| Get symbol                                                       |
//+------------------------------------------------------------------+
string MarketDataCollector::GetSymbol()
{
    return m_symbol;
}

//+------------------------------------------------------------------+
//| Get last data update time                                        |
//+------------------------------------------------------------------+
datetime MarketDataCollector::GetLastDataUpdate()
{
    return m_lastDataUpdate;
}

//+------------------------------------------------------------------+
//| Get data validation errors count                                 |
//+------------------------------------------------------------------+
int MarketDataCollector::GetDataValidationErrors()
{
    return m_dataValidationErrors;
}

//+------------------------------------------------------------------+
//| Set news data in market snapshot                                |
//+------------------------------------------------------------------+
void MarketDataCollector::SetNewsData(MarketSnapshot &snapshot, bool filterActive, int minutesToNews, string nextEvent, string status)
{
    snapshot.newsFilterActive = filterActive;
    snapshot.minutesToNextNews = minutesToNews;
    snapshot.nextNewsEvent = nextEvent;
    snapshot.newsStatus = status;
}

#endif // MARKET_DATA_COLLECTOR_MQH