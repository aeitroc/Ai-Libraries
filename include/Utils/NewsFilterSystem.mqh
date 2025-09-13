//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                           NewsFilterSystem.mqh   |
//|                                  AI Trading Engine News Filter   |
//|                                                                  |
//+------------------------------------------------------------------+
#property copyright "AI Trading Engine"
#property version   "1.00"

//+------------------------------------------------------------------+
//| News Event Structure                                             |
//+------------------------------------------------------------------+
struct NewsEvent {
    datetime eventTime;
    string currency;
    string title;
    string impact;          // High, Medium, Low
    string forecast;
    string previous;
    bool isHighImpact;
    int minutesUntilEvent;
};

//+------------------------------------------------------------------+
//| News Filter System Class                                        |
//+------------------------------------------------------------------+
class NewsFilterSystem {
private:
    NewsEvent m_newsEvents[];
    datetime m_lastUpdate;
    int m_filterMinutes;
    bool m_isInitialized;
    string m_tradedCurrencies[];
    
    // Internal methods
    bool FetchNewsCalendar();
    bool ParseNewsResponse(string response);
    bool IsRelevantCurrency(string currency);
    void UpdateEventTiming();
    string BuildForexFactoryURL();
    string CountryToCurrency(string country);
    
public:
    // Constructor/Destructor
    NewsFilterSystem();
    ~NewsFilterSystem();
    
    // Initialization
    bool Initialize(int filterMinutes = 60);
    void SetTradedCurrencies(string &currencies[]);
    
    // Main functionality
    bool UpdateNewsCalendar();
    bool IsNewsFilterActive();
    int GetMinutesToNextNews();
    string GetNextHighImpactEvent();
    bool ShouldAvoidTrading();
    
    // Information methods
    int GetNewsEventCount();
    NewsEvent GetNewsEvent(int index);
    string GetNewsStatus();
    datetime GetLastUpdateTime();
    
    // Utility methods
    void PrintNewsEvents();
    bool IsMarketHours();
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
NewsFilterSystem::NewsFilterSystem() {
    m_lastUpdate = 0;
    m_filterMinutes = 60;
    m_isInitialized = false;
    ArrayResize(m_newsEvents, 0);
    ArrayResize(m_tradedCurrencies, 0);
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
NewsFilterSystem::~NewsFilterSystem() {
    ArrayFree(m_newsEvents);
    ArrayFree(m_tradedCurrencies);
}

//+------------------------------------------------------------------+
//| Initialize the news filter system                               |
//+------------------------------------------------------------------+
bool NewsFilterSystem::Initialize(int filterMinutes = 60) {
    m_filterMinutes = filterMinutes;
    
    // Set default traded currencies based on current symbol
    string symbol = Symbol();
    ArrayResize(m_tradedCurrencies, 2);
    m_tradedCurrencies[0] = StringSubstr(symbol, 0, 3);  // Base currency
    m_tradedCurrencies[1] = StringSubstr(symbol, 3, 3);  // Quote currency
    
    Print("[NewsFilter] Initialized with ", m_filterMinutes, " minute filter window");
    Print("[NewsFilter] Monitoring currencies: ", m_tradedCurrencies[0], ", ", m_tradedCurrencies[1]);
    
    // Initial news calendar fetch
    bool result = UpdateNewsCalendar();
    m_isInitialized = result;
    
    return result;
}

//+------------------------------------------------------------------+
//| Set traded currencies to monitor                                |
//+------------------------------------------------------------------+
void NewsFilterSystem::SetTradedCurrencies(string &currencies[]) {
    ArrayResize(m_tradedCurrencies, ArraySize(currencies));
    for(int i = 0; i < ArraySize(currencies); i++) {
        m_tradedCurrencies[i] = currencies[i];
    }
    Print("[NewsFilter] Updated traded currencies: ", ArraySize(m_tradedCurrencies), " currencies");
}

//+------------------------------------------------------------------+
//| Update news calendar from ForexFactory                          |
//+------------------------------------------------------------------+
bool NewsFilterSystem::UpdateNewsCalendar() {
    // Check if update is needed (every hour)
    datetime currentTime = TimeCurrent();
    if(currentTime - m_lastUpdate < 3600) {  // 1 hour
        UpdateEventTiming();  // Update timing for existing events
        return true;
    }
    
    Print("[NewsFilter] Fetching news calendar from ForexFactory...");
    
    string url = BuildForexFactoryURL();
    string headers = "User-Agent: Mozilla/5.0 (compatible; MT5 EA)\r\n";
    
    char data[];
    char result[];
    string resultHeaders;
    
    // Make HTTP request
    int timeout = 10000;  // 10 seconds
    int res = WebRequest("GET", url, headers, timeout, data, result, resultHeaders);
    
    if(res == -1) {
        int error = GetLastError();
        Print("[NewsFilter] ERROR: WebRequest failed. Error: ", error);
        Print("[NewsFilter] Make sure to add 'forexfactory.com' to MT5 WebRequest URL list");
        return false;
    }
    
    if(res != 200) {
        Print("[NewsFilter] ERROR: HTTP ", res, " response from ForexFactory");
        return false;
    }
    
    // Convert response to string
    string response = CharArrayToString(result);
    
    // Parse the response
    bool parseResult = ParseNewsResponse(response);
    
    if(parseResult) {
        m_lastUpdate = currentTime;
        UpdateEventTiming();
        Print("[NewsFilter] Successfully updated news calendar. Events loaded: ", ArraySize(m_newsEvents));
    } else {
        Print("[NewsFilter] ERROR: Failed to parse news response");
    }
    
    return parseResult;
}

//+------------------------------------------------------------------+
//| Build ForexFactory API URL                                      |
//+------------------------------------------------------------------+
string NewsFilterSystem::BuildForexFactoryURL() {
    // Get current week's start and end dates
    datetime now = TimeCurrent();
    MqlDateTime dt;
    TimeToStruct(now, dt);
    
    // Calculate start of week (Monday)
    int daysFromMonday = (dt.day_of_week == 0) ? 6 : dt.day_of_week - 1;
    datetime weekStart = now - daysFromMonday * 86400;
    
    // Calculate end of week (Sunday)
    datetime weekEnd = weekStart + 6 * 86400;
    
    // Format dates for URL
    TimeToStruct(weekStart, dt);
    string startDate = StringFormat("%04d-%02d-%02d", dt.year, dt.mon, dt.day);
    
    TimeToStruct(weekEnd, dt);
    string endDate = StringFormat("%04d-%02d-%02d", dt.year, dt.mon, dt.day);
    
    // Build URL for ForexFactory calendar
    string url = "https://nfs.faireconomy.media/ff_calendar_thisweek.json";
    
    Print("[NewsFilter] Fetching news for period: ", startDate, " to ", endDate);
    
    return url;
}

//+------------------------------------------------------------------+
//| Parse news response from ForexFactory                           |
//+------------------------------------------------------------------+
bool NewsFilterSystem::ParseNewsResponse(string response) {
    // Clear existing events
    ArrayResize(m_newsEvents, 0);
    
    // Simple JSON parsing for ForexFactory format
    // Note: This is a simplified parser - in production, use a proper JSON library
    
    int eventCount = 0;
    int pos = 0;
    
    // Look for event objects in the JSON
    while(pos < StringLen(response)) {
        int startPos = StringFind(response, "\"title\":", pos);
        if(startPos == -1) break;
        
        // Extract event data
        NewsEvent event;
        
        // Extract title
        int titleStart = StringFind(response, "\"", startPos + 8) + 1;
        int titleEnd = StringFind(response, "\"", titleStart);
        if(titleEnd > titleStart) {
            event.title = StringSubstr(response, titleStart, titleEnd - titleStart);
        }
        
        // Extract currency
        int currencyPos = StringFind(response, "\"country\":", startPos);
        if(currencyPos > startPos && currencyPos < startPos + 500) {
            int currStart = StringFind(response, "\"", currencyPos + 10) + 1;
            int currEnd = StringFind(response, "\"", currStart);
            if(currEnd > currStart) {
                string country = StringSubstr(response, currStart, currEnd - currStart);
                event.currency = CountryToCurrency(country);
            }
        }
        
        // Extract impact
        int impactPos = StringFind(response, "\"impact\":", startPos);
        if(impactPos > startPos && impactPos < startPos + 500) {
            int impStart = StringFind(response, "\"", impactPos + 9) + 1;
            int impEnd = StringFind(response, "\"", impStart);
            if(impEnd > impStart) {
                event.impact = StringSubstr(response, impStart, impEnd - impStart);
                event.isHighImpact = (event.impact == "High");
            }
        }
        
        // Extract date/time
        int datePos = StringFind(response, "\"date\":", startPos);
        if(datePos > startPos && datePos < startPos + 500) {
            int dateStart = StringFind(response, "\"", datePos + 7) + 1;
            int dateEnd = StringFind(response, "\"", dateStart);
            if(dateEnd > dateStart) {
                string dateStr = StringSubstr(response, dateStart, dateEnd - dateStart);
                event.eventTime = StringToTime(dateStr);
            }
        }
        
        // Only add relevant high-impact events
        if(event.isHighImpact && IsRelevantCurrency(event.currency)) {
            ArrayResize(m_newsEvents, eventCount + 1);
            m_newsEvents[eventCount] = event;
            eventCount++;
        }
        
        pos = titleEnd + 1;
        
        // Limit to prevent infinite loops
        if(eventCount > 100) break;
    }
    
    Print("[NewsFilter] Parsed ", eventCount, " relevant high-impact events");
    return eventCount > 0;
}

//+------------------------------------------------------------------+
//| Convert country code to currency                                |
//+------------------------------------------------------------------+
string NewsFilterSystem::CountryToCurrency(string country) {
    if(country == "USD") return "USD";
    if(country == "EUR") return "EUR";
    if(country == "GBP") return "GBP";
    if(country == "JPY") return "JPY";
    if(country == "AUD") return "AUD";
    if(country == "CAD") return "CAD";
    if(country == "CHF") return "CHF";
    if(country == "NZD") return "NZD";
    
    // Map country names to currencies
    if(StringFind(country, "United States") >= 0) return "USD";
    if(StringFind(country, "Eurozone") >= 0 || StringFind(country, "Germany") >= 0) return "EUR";
    if(StringFind(country, "United Kingdom") >= 0) return "GBP";
    if(StringFind(country, "Japan") >= 0) return "JPY";
    if(StringFind(country, "Australia") >= 0) return "AUD";
    if(StringFind(country, "Canada") >= 0) return "CAD";
    if(StringFind(country, "Switzerland") >= 0) return "CHF";
    if(StringFind(country, "New Zealand") >= 0) return "NZD";
    
    return country;  // Return as-is if no mapping found
}

//+------------------------------------------------------------------+
//| Check if currency is relevant for trading                       |
//+------------------------------------------------------------------+
bool NewsFilterSystem::IsRelevantCurrency(string currency) {
    for(int i = 0; i < ArraySize(m_tradedCurrencies); i++) {
        if(m_tradedCurrencies[i] == currency) {
            return true;
        }
    }
    return false;
}

//+------------------------------------------------------------------+
//| Update timing for all events                                    |
//+------------------------------------------------------------------+
void NewsFilterSystem::UpdateEventTiming() {
    datetime currentTime = TimeCurrent();
    
    for(int i = 0; i < ArraySize(m_newsEvents); i++) {
        m_newsEvents[i].minutesUntilEvent = (int)((m_newsEvents[i].eventTime - currentTime) / 60);
    }
}

//+------------------------------------------------------------------+
//| Check if news filter is currently active                        |
//+------------------------------------------------------------------+
bool NewsFilterSystem::IsNewsFilterActive() {
    if(!m_isInitialized) return false;
    
    UpdateEventTiming();
    
    for(int i = 0; i < ArraySize(m_newsEvents); i++) {
        if(m_newsEvents[i].isHighImpact && 
           m_newsEvents[i].minutesUntilEvent >= 0 && 
           m_newsEvents[i].minutesUntilEvent <= m_filterMinutes) {
            return true;
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Get minutes to next high-impact news event                      |
//+------------------------------------------------------------------+
int NewsFilterSystem::GetMinutesToNextNews() {
    if(!m_isInitialized) return -1;
    
    UpdateEventTiming();
    
    int minMinutes = INT_MAX;
    
    for(int i = 0; i < ArraySize(m_newsEvents); i++) {
        if(m_newsEvents[i].isHighImpact && m_newsEvents[i].minutesUntilEvent > 0) {
            if(m_newsEvents[i].minutesUntilEvent < minMinutes) {
                minMinutes = m_newsEvents[i].minutesUntilEvent;
            }
        }
    }
    
    return (minMinutes == INT_MAX) ? -1 : minMinutes;
}

//+------------------------------------------------------------------+
//| Get next high-impact event description                          |
//+------------------------------------------------------------------+
string NewsFilterSystem::GetNextHighImpactEvent() {
    if(!m_isInitialized) return "News system not initialized";
    
    UpdateEventTiming();
    
    int minMinutes = INT_MAX;
    string nextEvent = "No upcoming high-impact events";
    
    for(int i = 0; i < ArraySize(m_newsEvents); i++) {
        if(m_newsEvents[i].isHighImpact && m_newsEvents[i].minutesUntilEvent > 0) {
            if(m_newsEvents[i].minutesUntilEvent < minMinutes) {
                minMinutes = m_newsEvents[i].minutesUntilEvent;
                nextEvent = m_newsEvents[i].currency + ": " + m_newsEvents[i].title + 
                           " (in " + IntegerToString(minMinutes) + " min)";
            }
        }
    }
    
    return nextEvent;
}

//+------------------------------------------------------------------+
//| Check if trading should be avoided                              |
//+------------------------------------------------------------------+
bool NewsFilterSystem::ShouldAvoidTrading() {
    return IsNewsFilterActive();
}

//+------------------------------------------------------------------+
//| Get total number of news events                                 |
//+------------------------------------------------------------------+
int NewsFilterSystem::GetNewsEventCount() {
    return ArraySize(m_newsEvents);
}

//+------------------------------------------------------------------+
//| Get specific news event by index                                |
//+------------------------------------------------------------------+
NewsEvent NewsFilterSystem::GetNewsEvent(int index) {
    NewsEvent emptyEvent = {};
    
    if(index < 0 || index >= ArraySize(m_newsEvents)) {
        return emptyEvent;
    }
    
    return m_newsEvents[index];
}

//+------------------------------------------------------------------+
//| Get news system status string                                   |
//+------------------------------------------------------------------+
string NewsFilterSystem::GetNewsStatus() {
    if(!m_isInitialized) {
        return "❌ Not initialized";
    }
    
    if(IsNewsFilterActive()) {
        int minutes = GetMinutesToNextNews();
        return "🔴 FILTER ACTIVE (" + IntegerToString(minutes) + "min)";
    }
    
    int nextNews = GetMinutesToNextNews();
    if(nextNews > 0) {
        return "🟡 Next: " + IntegerToString(nextNews) + "min";
    }
    
    return "🟢 Clear to trade";
}

//+------------------------------------------------------------------+
//| Get last update time                                            |
//+------------------------------------------------------------------+
datetime NewsFilterSystem::GetLastUpdateTime() {
    return m_lastUpdate;
}

//+------------------------------------------------------------------+
//| Print all news events for debugging                             |
//+------------------------------------------------------------------+
void NewsFilterSystem::PrintNewsEvents() {
    Print("[NewsFilter] === NEWS EVENTS DEBUG ===");
    Print("[NewsFilter] Total events: ", ArraySize(m_newsEvents));
    
    for(int i = 0; i < ArraySize(m_newsEvents); i++) {
        Print("[NewsFilter] Event ", i, ": ", 
              m_newsEvents[i].currency, " - ", 
              m_newsEvents[i].title, " - ",
              m_newsEvents[i].impact, " - ",
              "In ", m_newsEvents[i].minutesUntilEvent, " minutes");
    }
    
    Print("[NewsFilter] === END DEBUG ===");
}

//+------------------------------------------------------------------+
//| Check if market is in trading hours                             |
//+------------------------------------------------------------------+
bool NewsFilterSystem::IsMarketHours() {
    MqlDateTime dt;
    TimeToStruct(TimeCurrent(), dt);
    
    // Avoid weekend
    if(dt.day_of_week == 0 || dt.day_of_week == 6) {
        return false;
    }
    
    // Simple market hours check (can be enhanced)
    int hour = dt.hour;
    return (hour >= 1 && hour <= 22);  // Basic 24/5 market hours
}