//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                              TradingHours.mqh |
//|                    Production-Ready Trading Hours Management    |
//+------------------------------------------------------------------+
#property copyright "AI Trading Engine"
#property link      ""
#property strict

//+------------------------------------------------------------------+
//| Trading Hours Management Class                                  |
//+------------------------------------------------------------------+
class CTradingHours
{
private:
    int m_cachedOffset;
    datetime m_lastOffsetCheck;
    int m_offsetCacheDuration; // 1 hour cache duration
    
    // Time window fields are interpreted in the selected reference frame (local or broker)
    int m_startHourRef;
    int m_startMinuteRef;
    int m_endHourRef;
    int m_endMinuteRef;
    
    bool m_useLocalTime;        // true = use TimeLocal(); false = use broker TimeCurrent()
    bool m_enableFridayCutoff;  // optional Friday cutoff logic (disabled by default)
    //+------------------------------------------------------------------+
    //| Normalize hour to 0-23 range handling negative values          |
    //+------------------------------------------------------------------+
    int NormalizeHour(int hour)
    {
        while (hour < 0) hour += 24;
        return hour % 24;
    }

    //+------------------------------------------------------------------+
    //| Basic DST detection (simplified)                               |
    //+------------------------------------------------------------------+
    bool IsDaylightSavingTime(datetime check_time)
    {
        MqlDateTime dt;
        TimeToStruct(check_time, dt);

        // Simplified DST check - production should use broker-specific rules
        if (dt.mon >= 3 && dt.mon <= 10) {
            if (dt.mon > 3 && dt.mon < 10) return true;
            if (dt.mon == 3 && dt.day >= 25) return true;
            if (dt.mon == 10 && dt.day <= 25) return true;
        }
        return false;
    }

public:
    //+------------------------------------------------------------------+
    //| Constructor                                                      |
    //+------------------------------------------------------------------+
    CTradingHours()
      : m_cachedOffset(0), m_lastOffsetCheck(0), m_offsetCacheDuration(3600),
        m_startHourRef(8), m_startMinuteRef(0), m_endHourRef(22), m_endMinuteRef(0),
        m_useLocalTime(true), m_enableFridayCutoff(false) {}

    //+------------------------------------------------------------------+
    //| Configure daily trading window (GMT)                              |
    //+------------------------------------------------------------------+
    // When using local time, these are local hours/minutes. When using broker time, these are broker hours/minutes.
    void SetTradingWindowGMT(int startHour, int startMinute, int endHour, int endMinute)
    {
        m_startHourRef = NormalizeHour(startHour);
        m_endHourRef   = NormalizeHour(endHour);
        m_startMinuteRef = MathMax(0, MathMin(59, startMinute));
        m_endMinuteRef   = MathMax(0, MathMin(59, endMinute));
    }

    // Explicit helper for local-time configuration
    void SetTradingWindowLocal(int startHour, int startMinute, int endHour, int endMinute)
    {
        SetUseLocalTime(true);
        SetTradingWindowGMT(startHour, startMinute, endHour, endMinute);
    }

    // Toggle reference time source
    void SetUseLocalTime(bool useLocal)
    {
        m_useLocalTime = useLocal;
    }

    // Optional Friday cutoff behavior (disabled by default)
    void SetFridayCutoffEnabled(bool enabled)
    {
        m_enableFridayCutoff = enabled;
    }

    //+------------------------------------------------------------------+
    //| Get broker timezone offset with caching and error handling     |
    //+------------------------------------------------------------------+
    int GetBrokerTimezoneOffset()
    {
        datetime current_time = TimeCurrent();

        // Use cached offset if recent
        if (current_time - m_lastOffsetCheck < m_offsetCacheDuration && m_cachedOffset != 0) {
            return m_cachedOffset;
        }

        datetime gmt_time = TimeGMT();
        datetime broker_time = TimeCurrent();

        long time_diff = (long)(broker_time - gmt_time);

        // Handle potential overflow
        if (time_diff > INT_MAX || time_diff < INT_MIN) {
            Print("ERROR: Timezone offset calculation overflow. Using default offset 0.");
            return 0;
        }

        int offset_seconds = (int)time_diff;
        int offset_hours = offset_seconds / 3600;

        // Round to nearest hour for fractional timezones
        if (MathAbs(offset_seconds % 3600) >= 1800) {
            offset_hours += (offset_seconds > 0) ? 1 : -1;
        }

        // Sanity check: offset should be between -12 and +14
        if (offset_hours < -12 || offset_hours > 14) {
            Print("WARNING: Unusual timezone offset detected: ", offset_hours, " hours. Using default 0.");
            offset_hours = 0;
        }

        m_cachedOffset = offset_hours;
        m_lastOffsetCheck = current_time;

        return offset_hours;
    }

    // Local timezone offset (hours) from GMT based on terminal's local clock
    int GetLocalTimezoneOffset()
    {
        datetime gmt_time = TimeGMT();
        datetime local_time = TimeLocal();
        long time_diff = (long)(local_time - gmt_time);
        if (time_diff > INT_MAX || time_diff < INT_MIN) return 0;
        int offset_seconds = (int)time_diff;
        int offset_hours = offset_seconds / 3600;
        if (MathAbs(offset_seconds % 3600) >= 1800)
            offset_hours += (offset_seconds > 0) ? 1 : -1;
        if (offset_hours < -12 || offset_hours > 14) offset_hours = 0;
        return offset_hours;
    }

    //+------------------------------------------------------------------+
    //| Check if current time is within trading window                  |
    //+------------------------------------------------------------------+
    bool IsWithinTradingHours()
    {
        MqlDateTime refTimeStruct;
        datetime now = m_useLocalTime ? TimeLocal() : TimeCurrent();
        TimeToStruct(now, refTimeStruct);

        // Weekend check (always block Saturday). Sunday allowed per user window.
        if (refTimeStruct.day_of_week == 6) return false; // Saturday

        // Optional Friday cutoff (local or broker, based on reference)
        if (m_enableFridayCutoff && refTimeStruct.day_of_week == 5)
        {
            // 21:00 cutoff when using GMT basis; with local reference it's 21:00 local
            if (refTimeStruct.hour >= 21) return false;
        }

        // Daily trading hours check (interpreted in the selected reference frame)
        int minutesSinceMidnight = refTimeStruct.hour * 60 + refTimeStruct.min;
        int startMinutes = m_startHourRef * 60 + m_startMinuteRef;
        int endMinutes   = m_endHourRef   * 60 + m_endMinuteRef;

        // Handle day rollover
        if (startMinutes <= endMinutes)
            return (minutesSinceMidnight >= startMinutes && minutesSinceMidnight < endMinutes);
        else
            return (minutesSinceMidnight >= startMinutes || minutesSinceMidnight < endMinutes);
    }

    //+------------------------------------------------------------------+
    //| Get detailed trading status for logging                         |
    //+------------------------------------------------------------------+
    string GetTradingHoursStatus()
    {
        if (m_useLocalTime)
        {
            int offset = GetLocalTimezoneOffset();
            return StringFormat("Trading Hours: %02d:%02d-%02d:%02d (Local Time, GMT%+d)",
                               m_startHourRef, m_startMinuteRef, m_endHourRef, m_endMinuteRef, offset);
        }
        else
        {
            int offset = GetBrokerTimezoneOffset();
            return StringFormat("Trading Hours: %02d:%02d-%02d:%02d (Broker Time, GMT%+d)",
                               m_startHourRef, m_startMinuteRef, m_endHourRef, m_endMinuteRef, offset);
        }
    }

    //+------------------------------------------------------------------+
    //| Get comprehensive time debugging information                    |
    //+------------------------------------------------------------------+
    void PrintTimeDebugInfo()
    {
        datetime gmt = TimeGMT();
        datetime broker = TimeCurrent();
        datetime local = TimeLocal();

        MqlDateTime gmtStruct, brokerStruct, localStruct;
        TimeToStruct(gmt, gmtStruct);
        TimeToStruct(broker, brokerStruct);
        TimeToStruct(local, localStruct);

        int offset = m_useLocalTime ? GetLocalTimezoneOffset() : GetBrokerTimezoneOffset();
        bool canTrade = IsWithinTradingHours();

        Print("=== ENHANCED TIME DEBUG ===");
        Print(StringFormat("GMT Time:    %04d.%02d.%02d %02d:%02d:%02d",
              gmtStruct.year, gmtStruct.mon, gmtStruct.day,
              gmtStruct.hour, gmtStruct.min, gmtStruct.sec));
        Print(StringFormat("Broker Time: %04d.%02d.%02d %02d:%02d:%02d (Day %d)",
              brokerStruct.year, brokerStruct.mon, brokerStruct.day,
              brokerStruct.hour, brokerStruct.min, brokerStruct.sec, brokerStruct.day_of_week));
        Print(StringFormat("Local Time:  %04d.%02d.%02d %02d:%02d:%02d (Day %d)",
              localStruct.year, localStruct.mon, localStruct.day,
              localStruct.hour, localStruct.min, localStruct.sec, localStruct.day_of_week));
        Print(StringFormat("Reference: %s | GMT%+d | %s",
              m_useLocalTime ? "Local" : "Broker", offset, GetTradingHoursStatus()));
        Print(StringFormat("Trading Status: %s", canTrade ? "ALLOWED" : "BLOCKED"));
        Print("============================");
    }
};
