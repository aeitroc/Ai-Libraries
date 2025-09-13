//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                              DecisionParser.mqh |
//|                     Enhanced AI Decision Parser with Fallbacks  |
//+------------------------------------------------------------------+

#ifndef DECISION_PARSER_MQH
#define DECISION_PARSER_MQH

#include "DecisionValidator.mqh"

//--- Parsing strategy enumeration
enum ParsingStrategy
{
    PARSING_STRATEGY_JSON,      // Primary JSON parsing
    PARSING_STRATEGY_REGEX,     // Secondary regex parsing
    PARSING_STRATEGY_TEXT,      // Tertiary text parsing
    PARSING_STRATEGY_FALLBACK   // Safe fallback
};

//+------------------------------------------------------------------+
//| Enhanced Decision Parser Class                                   |
//+------------------------------------------------------------------+
class DecisionParser
{
private:
    bool m_initialized;
    ErrorHandler* m_errorHandler;
    DecisionValidator* m_validator;
    
    // Parsing statistics
    int m_totalParsingAttempts;
    int m_successfulParsing;
    int m_jsonParsingSuccess;
    int m_regexParsingSuccess;
    int m_textParsingSuccess;
    int m_fallbackUsed;
    
    // Validation settings
    double m_minLotSize;
    double m_maxLotSize;
    int m_minStopLoss;
    int m_maxStopLoss;
    int m_minTakeProfit;
    int m_maxTakeProfit;
    double m_minRiskReward;
    
public:
    DecisionParser();
    ~DecisionParser();
    
    // Initialization
    bool Initialize(ErrorHandler* errorHandler = NULL);
    void Shutdown();
    
    // Main parsing methods
    bool ParseAIResponse(string rawResponse, AIDecision &decision);
    bool ParseAIResponseWithValidation(string rawResponse, string symbol, AIDecision &decision, DecisionQualityMetrics &metrics);
    bool ParseWithStrategy(string response, AIDecision &decision, ParsingStrategy strategy);
    
    // Individual parsing strategies
    bool ParseJSON(string response, AIDecision &decision);
    bool ParseWithRegex(string response, AIDecision &decision);
    bool ParseText(string response, AIDecision &decision);
    void CreateFallbackDecision(AIDecision &decision, string reason = "");
    
    // Decision validation
    bool ValidateDecision(AIDecision &decision);
    bool ValidateAction(string &action);
    bool ValidateLotSize(double &lotSize);
    bool ValidateStopLoss(int &stopLoss);
    bool ValidateTakeProfit(int &takeProfit, int stopLoss);
    bool ValidateRiskReward(int stopLoss, int takeProfit);
    
    // Auto-correction methods
    void AutoCorrectDecision(AIDecision &decision);
    double CorrectLotSize(double lotSize);
    int CorrectStopLoss(int stopLoss);
    int CorrectTakeProfit(int takeProfit, int stopLoss);
    
    // Utility methods
    string ExtractJSONFromResponse(string response);
    string ExtractValueByKey(string text, string key);
    double ParseDoubleValue(string value);
    int ParseIntValue(string value);
    string CleanStringValue(string value);
    
    // Statistics and monitoring
    double GetParsingSuccessRate();
    string GetParsingStatistics();
    void ResetStatistics();
    
    // Configuration
    void SetValidationLimits(double minLot, double maxLot, int minSL, int maxSL, 
                           int minTP, int maxTP, double minRR);
    void ConfigureAdvancedValidation(double minConfidence, double minQuality, double maxSpread,
                                   double minVol, double maxVol);
    
    // Advanced validation methods
    DecisionValidator* GetValidator();
    bool IsAdvancedValidationEnabled();
    
    bool IsInitialized();
    
private:
    void LogParsingAttempt(ParsingStrategy strategy, bool success, string details = "");
    bool IsValidAction(string action);
    string NormalizeAction(string action);
    bool ContainsNumericValue(string text);
    string RemoveQuotes(string text);
    string RemoveExtraSpaces(string text);
    string GetQualityRating(double qualityScore);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
DecisionParser::DecisionParser()
{
    m_initialized = false;
    m_errorHandler = NULL;
    m_validator = NULL;
    
    // Initialize statistics
    m_totalParsingAttempts = 0;
    m_successfulParsing = 0;
    m_jsonParsingSuccess = 0;
    m_regexParsingSuccess = 0;
    m_textParsingSuccess = 0;
    m_fallbackUsed = 0;
    
    // Default validation limits
    m_minLotSize = 0.01;
    m_maxLotSize = 1.0;
    m_minStopLoss = 10;
    m_maxStopLoss = 100;
    m_minTakeProfit = 15;
    m_maxTakeProfit = 200;
    m_minRiskReward = 1.0;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
DecisionParser::~DecisionParser()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize decision parser                                       |
//+------------------------------------------------------------------+
bool DecisionParser::Initialize(ErrorHandler* errorHandler = NULL)
{
    m_errorHandler = errorHandler;
    
    // Initialize advanced decision validator
    m_validator = new DecisionValidator();
    if(m_validator == NULL)
    {
        Print("ERROR: Failed to create DecisionValidator");
        return false;
    }
    
    if(!m_validator.Initialize(m_errorHandler))
    {
        Print("ERROR: Failed to initialize DecisionValidator");
        delete m_validator;
        m_validator = NULL;
        return false;
    }
    
    m_initialized = true;
    
    Print("✓ DecisionParser initialized with advanced validation");
    Print("  - Validation Limits: Lot[", m_minLotSize, "-", m_maxLotSize, "], SL[", m_minStopLoss, "-", m_maxStopLoss, "], TP[", m_minTakeProfit, "-", m_maxTakeProfit, "]");
    Print("  - Min Risk:Reward Ratio: ", m_minRiskReward);
    Print("  - Advanced Validation: ENABLED");
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown decision parser                                         |
//+------------------------------------------------------------------+
void DecisionParser::Shutdown()
{
    if(!m_initialized) return;
    
    Print("DecisionParser shutting down...");
    Print("Final Parsing Statistics:");
    Print("  - Total Attempts: ", m_totalParsingAttempts);
    Print("  - Successful Parsing: ", m_successfulParsing);
    Print("  - JSON Success: ", m_jsonParsingSuccess);
    Print("  - Regex Success: ", m_regexParsingSuccess);
    Print("  - Text Success: ", m_textParsingSuccess);
    Print("  - Fallback Used: ", m_fallbackUsed);
    Print("  - Success Rate: ", DoubleToString(GetParsingSuccessRate(), 2), "%");
    
    // Clean up validator
    if(m_validator != NULL)
    {
        m_validator.Shutdown();
        delete m_validator;
        m_validator = NULL;
        Print("✓ DecisionValidator cleaned up");
    }
    
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Parse AI response with multiple fallback strategies             |
//+------------------------------------------------------------------+
bool DecisionParser::ParseAIResponse(string rawResponse, AIDecision &decision)
{
    if(!m_initialized)
    {
        Print("ERROR: DecisionParser not initialized");
        return false;
    }
    
    m_totalParsingAttempts++;
    
    // Initialize decision with defaults
    decision.action = "HOLD";
    decision.lotSize = 0.01;
    decision.stopLossPips = 50;
    decision.takeProfitPips = 100;
    decision.reasoning = "Parsing failed";
    decision.sourceTimeframe = "Unknown";
    decision.confidence = 0.0;
    decision.timestamp = TimeCurrent();
    decision.isValid = false;
    
    if(StringLen(rawResponse) == 0)
    {
        if(m_errorHandler != NULL)
            m_errorHandler.HandleParsingError("Empty AI response", "ParseAIResponse");
        
        CreateFallbackDecision(decision, "Empty response");
        return false;
    }
    
    // Strategy 1: JSON Parsing
    if(ParseWithStrategy(rawResponse, decision, PARSING_STRATEGY_JSON))
    {
        m_successfulParsing++;
        m_jsonParsingSuccess++;
        LogParsingAttempt(PARSING_STRATEGY_JSON, true, "JSON parsing successful");
        return true;
    }
    
    // Strategy 2: Regex Parsing
    if(ParseWithStrategy(rawResponse, decision, PARSING_STRATEGY_REGEX))
    {
        m_successfulParsing++;
        m_regexParsingSuccess++;
        LogParsingAttempt(PARSING_STRATEGY_REGEX, true, "Regex parsing successful");
        return true;
    }
    
    // Strategy 3: Text Parsing
    if(ParseWithStrategy(rawResponse, decision, PARSING_STRATEGY_TEXT))
    {
        m_successfulParsing++;
        m_textParsingSuccess++;
        LogParsingAttempt(PARSING_STRATEGY_TEXT, true, "Text parsing successful");
        return true;
    }
    
    // Strategy 4: Safe Fallback
    CreateFallbackDecision(decision, "All parsing strategies failed");
    m_fallbackUsed++;
    LogParsingAttempt(PARSING_STRATEGY_FALLBACK, true, "Using safe fallback");
    
    if(m_errorHandler != NULL)
        m_errorHandler.HandleParsingError(rawResponse, "All parsing strategies failed");
    
    return false;
}

//+------------------------------------------------------------------+
//| Parse with specific strategy                                     |
//+------------------------------------------------------------------+
bool DecisionParser::ParseWithStrategy(string response, AIDecision &decision, ParsingStrategy strategy)
{
    bool success = false;
    
    switch(strategy)
    {
        case PARSING_STRATEGY_JSON:
            success = ParseJSON(response, decision);
            break;
        case PARSING_STRATEGY_REGEX:
            success = ParseWithRegex(response, decision);
            break;
        case PARSING_STRATEGY_TEXT:
            success = ParseText(response, decision);
            break;
        case PARSING_STRATEGY_FALLBACK:
            CreateFallbackDecision(decision);
            success = true;
            break;
    }
    
    if(success)
    {
        // Validate and auto-correct the decision
        if(!ValidateDecision(decision))
        {
            AutoCorrectDecision(decision);
        }
        
        decision.isValid = ValidateDecision(decision);
        decision.timestamp = TimeCurrent();
    }
    
    return success;
}

//+------------------------------------------------------------------+
//| Parse JSON response                                              |
//+------------------------------------------------------------------+
bool DecisionParser::ParseJSON(string response, AIDecision &decision)
{
    // Extract JSON from OpenRouter response structure
    string jsonContent = ExtractJSONFromResponse(response);
    
    if(StringLen(jsonContent) == 0)
    {
        LogParsingAttempt(PARSING_STRATEGY_JSON, false, "No JSON content found");
        return false;
    }
    
    // Extract values from JSON
    decision.action = ExtractValueByKey(jsonContent, "action");
    decision.lotSize = ParseDoubleValue(ExtractValueByKey(jsonContent, "lot_size"));
    decision.stopLossPips = ParseIntValue(ExtractValueByKey(jsonContent, "stop_loss_pips"));
    decision.takeProfitPips = ParseIntValue(ExtractValueByKey(jsonContent, "take_profit_pips"));
    decision.reasoning = ExtractValueByKey(jsonContent, "reasoning");
    decision.sourceTimeframe = ExtractValueByKey(jsonContent, "source_timeframe");
    decision.confidence = ParseDoubleValue(ExtractValueByKey(jsonContent, "confidence"));
    
    // Validate extracted values
    if(StringLen(decision.action) == 0 || decision.lotSize <= 0)
    {
        LogParsingAttempt(PARSING_STRATEGY_JSON, false, "Invalid JSON values extracted");
        return false;
    }
    
    LogParsingAttempt(PARSING_STRATEGY_JSON, true, "JSON values extracted successfully");
    return true;
}

//+------------------------------------------------------------------+
//| Parse with regex patterns                                        |
//+------------------------------------------------------------------+
bool DecisionParser::ParseWithRegex(string response, AIDecision &decision)
{
    // Look for key-value patterns in the response
    string actionPattern = "action[\"':=\\s]*(BUY|SELL|HOLD)";
    string lotPattern = "lot[_\\s]*size[\"':=\\s]*([0-9.]+)";
    string slPattern = "stop[_\\s]*loss[_\\s]*pips[\"':=\\s]*([0-9]+)";
    string tpPattern = "take[_\\s]*profit[_\\s]*pips[\"':=\\s]*([0-9]+)";
    
    // Extract action
    if(StringFind(response, "BUY") >= 0) decision.action = "BUY";
    else if(StringFind(response, "SELL") >= 0) decision.action = "SELL";
    else decision.action = "HOLD";
    
    // Extract numeric values using simple string search
    int lotPos = StringFind(response, "lot_size");
    if(lotPos >= 0)
    {
        string lotSubstr = StringSubstr(response, lotPos, 50);
        for(int i = 0; i < StringLen(lotSubstr); i++)
        {
            ushort ch = StringGetCharacter(lotSubstr, i);
            if((ch >= '0' && ch <= '9') || ch == '.')
            {
                string numStr = "";
                while(i < StringLen(lotSubstr))
                {
                    ch = StringGetCharacter(lotSubstr, i);
                    if((ch >= '0' && ch <= '9') || ch == '.') numStr += CharToString(ch);
                    else break;
                    i++;
                }
                decision.lotSize = StringToDouble(numStr);
                break;
            }
        }
    }
    
    // Extract stop loss
    int slPos = StringFind(response, "stop_loss_pips");
    if(slPos >= 0)
    {
        string slSubstr = StringSubstr(response, slPos, 50);
        for(int i = 0; i < StringLen(slSubstr); i++)
        {
            ushort ch = StringGetCharacter(slSubstr, i);
            if(ch >= '0' && ch <= '9')
            {
                string numStr = "";
                while(i < StringLen(slSubstr))
                {
                    ch = StringGetCharacter(slSubstr, i);
                    if(ch >= '0' && ch <= '9') numStr += CharToString(ch);
                    else break;
                    i++;
                }
                decision.stopLossPips = (int)StringToInteger(numStr);
                break;
            }
        }
    }
    
    // Extract take profit
    int tpPos = StringFind(response, "take_profit_pips");
    if(tpPos >= 0)
    {
        string tpSubstr = StringSubstr(response, tpPos, 50);
        for(int i = 0; i < StringLen(tpSubstr); i++)
        {
            ushort ch = StringGetCharacter(tpSubstr, i);
            if(ch >= '0' && ch <= '9')
            {
                string numStr = "";
                while(i < StringLen(tpSubstr))
                {
                    ch = StringGetCharacter(tpSubstr, i);
                    if(ch >= '0' && ch <= '9') numStr += CharToString(ch);
                    else break;
                    i++;
                }
                decision.takeProfitPips = (int)StringToInteger(numStr);
                break;
            }
        }
    }
    
    // Set defaults if not found
    if(decision.lotSize <= 0) decision.lotSize = 0.01;
    if(decision.stopLossPips <= 0) decision.stopLossPips = 50;
    if(decision.takeProfitPips <= 0) decision.takeProfitPips = 100;
    
    decision.reasoning = "Regex parsing";
    decision.sourceTimeframe = "Unknown";
    decision.confidence = 0.5;
    
    LogParsingAttempt(PARSING_STRATEGY_REGEX, true, "Regex parsing completed");
    return true;
}

//+------------------------------------------------------------------+
//| Parse plain text response                                        |
//+------------------------------------------------------------------+
bool DecisionParser::ParseText(string response, AIDecision &decision)
{
    // Convert to uppercase for easier matching
    string upperResponse = response;
    StringToUpper(upperResponse);
    
    // Determine action based on keywords
    if(StringFind(upperResponse, "BUY") >= 0 || StringFind(upperResponse, "LONG") >= 0)
        decision.action = "BUY";
    else if(StringFind(upperResponse, "SELL") >= 0 || StringFind(upperResponse, "SHORT") >= 0)
        decision.action = "SELL";
    else
        decision.action = "HOLD";
    
    // Look for any numeric values and assign them logically
    double numbers[10];
    int numberCount = 0;
    
    for(int i = 0; i < StringLen(response) && numberCount < 10; i++)
    {
        ushort ch = StringGetCharacter(response, i);
        if((ch >= '0' && ch <= '9') || ch == '.')
        {
            string numStr = "";
            while(i < StringLen(response))
            {
                ch = StringGetCharacter(response, i);
                if((ch >= '0' && ch <= '9') || ch == '.') numStr += CharToString(ch);
                else break;
                i++;
            }
            if(StringLen(numStr) > 0)
            {
                numbers[numberCount] = StringToDouble(numStr);
                numberCount++;
            }
        }
    }
    
    // Assign numbers based on typical ranges
    decision.lotSize = 0.01;
    decision.stopLossPips = 50;
    decision.takeProfitPips = 100;
    
    for(int i = 0; i < numberCount; i++)
    {
        if(numbers[i] >= 0.01 && numbers[i] <= 10.0) // Likely lot size
            decision.lotSize = numbers[i];
        else if(numbers[i] >= 10 && numbers[i] <= 200) // Could be SL or TP
        {
            if(decision.stopLossPips == 50) // First number in range
                decision.stopLossPips = (int)numbers[i];
            else if(decision.takeProfitPips == 100) // Second number in range
                decision.takeProfitPips = (int)numbers[i];
        }
    }
    
    decision.reasoning = "Text parsing";
    decision.sourceTimeframe = "Unknown";
    decision.confidence = 0.3;
    
    LogParsingAttempt(PARSING_STRATEGY_TEXT, true, "Text parsing completed");
    return true;
}

//+------------------------------------------------------------------+
//| Create safe fallback decision                                    |
//+------------------------------------------------------------------+
void DecisionParser::CreateFallbackDecision(AIDecision &decision, string reason = "")
{
    decision.action = "HOLD";
    decision.lotSize = 0.01;
    decision.stopLossPips = 50;
    decision.takeProfitPips = 100;
    decision.reasoning = StringLen(reason) > 0 ? reason : "Safe fallback decision";
    decision.sourceTimeframe = "Fallback";
    decision.confidence = 0.0;
    decision.timestamp = TimeCurrent();
    decision.isValid = true; // Fallback is always valid
    
    LogParsingAttempt(PARSING_STRATEGY_FALLBACK, true, decision.reasoning);
}

//+------------------------------------------------------------------+
//| Validate complete decision                                       |
//+------------------------------------------------------------------+
bool DecisionParser::ValidateDecision(AIDecision &decision)
{
    bool valid = true;
    
    if(!ValidateAction(decision.action)) valid = false;
    if(!ValidateLotSize(decision.lotSize)) valid = false;
    if(!ValidateStopLoss(decision.stopLossPips)) valid = false;
    if(!ValidateTakeProfit(decision.takeProfitPips, decision.stopLossPips)) valid = false;
    if(!ValidateRiskReward(decision.stopLossPips, decision.takeProfitPips)) valid = false;
    
    return valid;
}

//+------------------------------------------------------------------+
//| Validate action                                                  |
//+------------------------------------------------------------------+
bool DecisionParser::ValidateAction(string &action)
{
    action = NormalizeAction(action);
    return IsValidAction(action);
}

//+------------------------------------------------------------------+
//| Validate lot size                                                |
//+------------------------------------------------------------------+
bool DecisionParser::ValidateLotSize(double &lotSize)
{
    return (lotSize >= m_minLotSize && lotSize <= m_maxLotSize);
}

//+------------------------------------------------------------------+
//| Validate stop loss                                               |
//+------------------------------------------------------------------+
bool DecisionParser::ValidateStopLoss(int &stopLoss)
{
    return (stopLoss >= m_minStopLoss && stopLoss <= m_maxStopLoss);
}

//+------------------------------------------------------------------+
//| Validate take profit                                             |
//+------------------------------------------------------------------+
bool DecisionParser::ValidateTakeProfit(int &takeProfit, int stopLoss)
{
    return (takeProfit >= m_minTakeProfit && takeProfit <= m_maxTakeProfit);
}

//+------------------------------------------------------------------+
//| Validate risk reward ratio                                       |
//+------------------------------------------------------------------+
bool DecisionParser::ValidateRiskReward(int stopLoss, int takeProfit)
{
    if(stopLoss <= 0) return false;
    double ratio = (double)takeProfit / stopLoss;
    return (ratio >= m_minRiskReward);
}

//+------------------------------------------------------------------+
//| Auto-correct decision parameters                                 |
//+------------------------------------------------------------------+
void DecisionParser::AutoCorrectDecision(AIDecision &decision)
{
    decision.action = NormalizeAction(decision.action);
    decision.lotSize = CorrectLotSize(decision.lotSize);
    decision.stopLossPips = CorrectStopLoss(decision.stopLossPips);
    decision.takeProfitPips = CorrectTakeProfit(decision.takeProfitPips, decision.stopLossPips);
    
    Print("Decision auto-corrected: ", decision.action, " ", decision.lotSize, " lots, SL:", decision.stopLossPips, ", TP:", decision.takeProfitPips);
}

//+------------------------------------------------------------------+
//| Correct lot size                                                 |
//+------------------------------------------------------------------+
double DecisionParser::CorrectLotSize(double lotSize)
{
    if(lotSize < m_minLotSize) return m_minLotSize;
    if(lotSize > m_maxLotSize) return m_maxLotSize;
    return lotSize;
}

//+------------------------------------------------------------------+
//| Correct stop loss                                                |
//+------------------------------------------------------------------+
int DecisionParser::CorrectStopLoss(int stopLoss)
{
    if(stopLoss < m_minStopLoss) return m_minStopLoss;
    if(stopLoss > m_maxStopLoss) return m_maxStopLoss;
    return stopLoss;
}

//+------------------------------------------------------------------+
//| Correct take profit                                              |
//+------------------------------------------------------------------+
int DecisionParser::CorrectTakeProfit(int takeProfit, int stopLoss)
{
    // Ensure minimum risk-reward ratio
    int minTP = (int)(stopLoss * m_minRiskReward);
    if(takeProfit < minTP) takeProfit = minTP;
    
    if(takeProfit < m_minTakeProfit) return m_minTakeProfit;
    if(takeProfit > m_maxTakeProfit) return m_maxTakeProfit;
    return takeProfit;
}

//+------------------------------------------------------------------+
//| Extract JSON from OpenRouter response                            |
//+------------------------------------------------------------------+
string DecisionParser::ExtractJSONFromResponse(string response)
{
    // First try to find content field in OpenRouter response
    int contentStart = StringFind(response, "\"content\":");
    if(contentStart >= 0)
    {
        contentStart += 11; // Move past "content":"
        
        int contentEnd = -1;
        bool inEscape = false;
        
        for(int i = contentStart; i < StringLen(response); i++)
        {
            ushort ch = StringGetCharacter(response, i);
            
            if(inEscape)
            {
                inEscape = false;
                continue;
            }
            
            if(ch == '\\')
            {
                inEscape = true;
                continue;
            }
            
            if(ch == '"')
            {
                contentEnd = i;
                break;
            }
        }
        
        if(contentEnd > contentStart)
        {
            string content = StringSubstr(response, contentStart, contentEnd - contentStart);
            
            // Unescape the content
            StringReplace(content, "\\\"", "\"");
            StringReplace(content, "\\n", "\n");
            StringReplace(content, "\\r", "\r");
            StringReplace(content, "\\\\", "\\");
            
            return content;
        }
    }
    
    // If no content field, look for direct JSON
    int jsonStart = StringFind(response, "{");
    if(jsonStart >= 0)
    {
        int braceCount = 0;
        int jsonEnd = -1;
        
        for(int i = jsonStart; i < StringLen(response); i++)
        {
            ushort ch = StringGetCharacter(response, i);
            if(ch == '{') braceCount++;
            if(ch == '}')
            {
                braceCount--;
                if(braceCount == 0)
                {
                    jsonEnd = i;
                    break;
                }
            }
        }
        
        if(jsonEnd > jsonStart)
        {
            return StringSubstr(response, jsonStart, jsonEnd - jsonStart + 1);
        }
    }
    
    return "";
}

//+------------------------------------------------------------------+
//| Extract value by key from JSON-like text                        |
//+------------------------------------------------------------------+
string DecisionParser::ExtractValueByKey(string text, string key)
{
    string searchPattern = "\"" + key + "\"";
    int keyPos = StringFind(text, searchPattern);
    
    if(keyPos < 0)
    {
        // Try without quotes
        keyPos = StringFind(text, key);
        if(keyPos < 0) return "";
    }
    
    // Find the colon
    int colonPos = StringFind(text, ":", keyPos);
    if(colonPos < 0) return "";
    
    // Skip whitespace after colon
    int valueStart = colonPos + 1;
    while(valueStart < StringLen(text))
    {
        ushort ch = StringGetCharacter(text, valueStart);
        if(ch != ' ' && ch != '\t' && ch != '\n' && ch != '\r') break;
        valueStart++;
    }
    
    if(valueStart >= StringLen(text)) return "";
    
    // Determine value end
    int valueEnd = valueStart;
    ushort startChar = StringGetCharacter(text, valueStart);
    
    if(startChar == '"') // String value
    {
        valueStart++; // Skip opening quote
        valueEnd = StringFind(text, "\"", valueStart);
        if(valueEnd < 0) valueEnd = StringLen(text);
    }
    else // Numeric or unquoted value
    {
        while(valueEnd < StringLen(text))
        {
            ushort ch = StringGetCharacter(text, valueEnd);
            if(ch == ',' || ch == '}' || ch == '\n' || ch == '\r') break;
            valueEnd++;
        }
    }
    
    if(valueEnd <= valueStart) return "";
    
    string value = StringSubstr(text, valueStart, valueEnd - valueStart);
    return CleanStringValue(value);
}

//+------------------------------------------------------------------+
//| Parse double value from string                                   |
//+------------------------------------------------------------------+
double DecisionParser::ParseDoubleValue(string value)
{
    if(StringLen(value) == 0) return 0.0;
    return StringToDouble(value);
}

//+------------------------------------------------------------------+
//| Parse integer value from string                                  |
//+------------------------------------------------------------------+
int DecisionParser::ParseIntValue(string value)
{
    if(StringLen(value) == 0) return 0;
    return (int)StringToInteger(value);
}

//+------------------------------------------------------------------+
//| Clean string value                                               |
//+------------------------------------------------------------------+
string DecisionParser::CleanStringValue(string value)
{
    value = RemoveQuotes(value);
    value = RemoveExtraSpaces(value);
    return value;
}

//+------------------------------------------------------------------+
//| Get parsing success rate                                         |
//+------------------------------------------------------------------+
double DecisionParser::GetParsingSuccessRate()
{
    if(m_totalParsingAttempts == 0) return 0.0;
    return (double)m_successfulParsing / m_totalParsingAttempts * 100.0;
}

//+------------------------------------------------------------------+
//| Get parsing statistics                                           |
//+------------------------------------------------------------------+
string DecisionParser::GetParsingStatistics()
{
    string stats = "Parsing Statistics:\n";
    stats += "Total Attempts: " + IntegerToString(m_totalParsingAttempts) + "\n";
    stats += "Successful: " + IntegerToString(m_successfulParsing) + "\n";
    stats += "JSON Success: " + IntegerToString(m_jsonParsingSuccess) + "\n";
    stats += "Regex Success: " + IntegerToString(m_regexParsingSuccess) + "\n";
    stats += "Text Success: " + IntegerToString(m_textParsingSuccess) + "\n";
    stats += "Fallback Used: " + IntegerToString(m_fallbackUsed) + "\n";
    stats += "Success Rate: " + DoubleToString(GetParsingSuccessRate(), 2) + "%";
    
    return stats;
}

//+------------------------------------------------------------------+
//| Set validation limits                                            |
//+------------------------------------------------------------------+
void DecisionParser::SetValidationLimits(double minLot, double maxLot, int minSL, int maxSL, 
                                        int minTP, int maxTP, double minRR)
{
    m_minLotSize = minLot;
    m_maxLotSize = maxLot;
    m_minStopLoss = minSL;
    m_maxStopLoss = maxSL;
    m_minTakeProfit = minTP;
    m_maxTakeProfit = maxTP;
    m_minRiskReward = minRR;
    
    Print("Validation limits updated: Lot[", minLot, "-", maxLot, "], SL[", minSL, "-", maxSL, "], TP[", minTP, "-", maxTP, "], RR:", minRR);
}

//+------------------------------------------------------------------+
//| Parse AI response with advanced validation                      |
//+------------------------------------------------------------------+
bool DecisionParser::ParseAIResponseWithValidation(string rawResponse, string symbol, AIDecision &decision, DecisionQualityMetrics &metrics)
{
    // First parse the response normally
    bool parseSuccess = ParseAIResponse(rawResponse, decision);
    
    if(!parseSuccess)
    {
        // Create default metrics for failed parsing
        metrics.confidenceScore = 0.0;
        metrics.marketConditionScore = 0.0;
        metrics.technicalScore = 0.0;
        metrics.riskScore = 0.0;
        metrics.overallQuality = 0.0;
        metrics.qualityRating = "POOR";
        metrics.shouldExecute = false;
        metrics.validationNotes = "Parsing failed - using fallback decision";
        return false;
    }
    
    // If parsing succeeded, validate with advanced validator
    if(m_validator != NULL && m_validator.IsInitialized())
    {
        return m_validator.ValidateDecision(decision, symbol, metrics);
    }
    else
    {
        // Fallback to basic validation if advanced validator not available
        metrics.confidenceScore = decision.confidence;
        metrics.marketConditionScore = 0.5;
        metrics.technicalScore = 0.5;
        metrics.riskScore = ValidateDecision(decision) ? 0.7 : 0.3;
        metrics.overallQuality = (metrics.confidenceScore + metrics.marketConditionScore + 
                                 metrics.technicalScore + metrics.riskScore) / 4.0;
        metrics.qualityRating = GetQualityRating(metrics.overallQuality);
        metrics.shouldExecute = ValidateDecision(decision);
        metrics.validationNotes = "Basic validation only - advanced validator not available";
        
        return metrics.shouldExecute;
    }
}

//+------------------------------------------------------------------+
//| Configure advanced validation thresholds                        |
//+------------------------------------------------------------------+
void DecisionParser::ConfigureAdvancedValidation(double minConfidence, double minQuality, double maxSpread,
                                                double minVol, double maxVol)
{
    if(m_validator != NULL && m_validator.IsInitialized())
    {
        m_validator.ConfigureThresholds(minConfidence, minQuality, maxSpread, minVol, maxVol);
        Print("Advanced validation thresholds configured");
    }
    else
    {
        Print("WARNING: Advanced validator not available - configuration ignored");
    }
}

//+------------------------------------------------------------------+
//| Get validator instance                                          |
//+------------------------------------------------------------------+
DecisionValidator* DecisionParser::GetValidator()
{
    return m_validator;
}

//+------------------------------------------------------------------+
//| Check if advanced validation is enabled                        |
//+------------------------------------------------------------------+
bool DecisionParser::IsAdvancedValidationEnabled()
{
    return (m_validator != NULL && m_validator.IsInitialized());
}

//+------------------------------------------------------------------+
//| Get quality rating (helper method)                             |
//+------------------------------------------------------------------+
string DecisionParser::GetQualityRating(double qualityScore)
{
    if(qualityScore >= 0.9) return "EXCELLENT";
    else if(qualityScore >= 0.75) return "GOOD";
    else if(qualityScore >= 0.6) return "FAIR";
    else return "POOR";
}

//+------------------------------------------------------------------+
//| Check if initialized                                             |
//+------------------------------------------------------------------+
bool DecisionParser::IsInitialized()
{
    return m_initialized;
}

//+------------------------------------------------------------------+
//| Log parsing attempt                                              |
//+------------------------------------------------------------------+
void DecisionParser::LogParsingAttempt(ParsingStrategy strategy, bool success, string details = "")
{
    string strategyName = "";
    switch(strategy)
    {
        case PARSING_STRATEGY_JSON: strategyName = "JSON"; break;
        case PARSING_STRATEGY_REGEX: strategyName = "REGEX"; break;
        case PARSING_STRATEGY_TEXT: strategyName = "TEXT"; break;
        case PARSING_STRATEGY_FALLBACK: strategyName = "FALLBACK"; break;
    }
    
    string logMessage = "PARSING[" + strategyName + "] " + (success ? "SUCCESS" : "FAILED");
    if(StringLen(details) > 0) logMessage += " - " + details;
    
    Print(logMessage);
}

//+------------------------------------------------------------------+
//| Check if action is valid                                         |
//+------------------------------------------------------------------+
bool DecisionParser::IsValidAction(string action)
{
    return (action == "BUY" || action == "SELL" || action == "HOLD");
}

//+------------------------------------------------------------------+
//| Normalize action string                                          |
//+------------------------------------------------------------------+
string DecisionParser::NormalizeAction(string action)
{
    StringToUpper(action);
    action = RemoveExtraSpaces(action);
    
    if(action == "LONG" || action == "B") return "BUY";
    if(action == "SHORT" || action == "S") return "SELL";
    if(action == "H" || action == "WAIT" || action == "NONE") return "HOLD";
    
    return action;
}

//+------------------------------------------------------------------+
//| Remove quotes from string                                        |
//+------------------------------------------------------------------+
string DecisionParser::RemoveQuotes(string text)
{
    StringReplace(text, "\"", "");
    StringReplace(text, "'", "");
    return text;
}

//+------------------------------------------------------------------+
//| Remove extra spaces from string                                  |
//+------------------------------------------------------------------+
string DecisionParser::RemoveExtraSpaces(string text)
{
    // Remove leading and trailing spaces
    while(StringLen(text) > 0 && StringGetCharacter(text, 0) == ' ')
        text = StringSubstr(text, 1);
    
    while(StringLen(text) > 0 && StringGetCharacter(text, StringLen(text) - 1) == ' ')
        text = StringSubstr(text, 0, StringLen(text) - 1);
    
    return text;
}

//+------------------------------------------------------------------+
//| Reset statistics                                                 |
//+------------------------------------------------------------------+
void DecisionParser::ResetStatistics()
{
    m_totalParsingAttempts = 0;
    m_successfulParsing = 0;
    m_jsonParsingSuccess = 0;
    m_regexParsingSuccess = 0;
    m_textParsingSuccess = 0;
    m_fallbackUsed = 0;
    
    Print("Parsing statistics reset");
}

#endif // DECISION_PARSER_MQH