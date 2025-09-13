//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                              PromptEngineer.mqh |
//|                     AI Prompt Engineering System for Trading     |
//+------------------------------------------------------------------+

#ifndef PROMPT_ENGINEER_MQH
#define PROMPT_ENGINEER_MQH

// Include MarketDataCollector for structure definitions
#include "../Utils/MarketDataCollector.mqh"

//--- Prompt template types
enum PromptTemplateType
{
    PROMPT_QWEN_CODER,      // Optimized for Qwen 2.5 Coder
    PROMPT_DEEPSEEK_R1,     // Optimized for DeepSeek R1
    PROMPT_GLM_AIR          // Optimized for GLM 4.5 Air
};

//--- Market context structure for prompt integration
struct MarketContext
{
    string symbol;
    string closedTimeframes;
    double currentBid;
    double currentAsk;
    double spread;
    string currentSession;
    
    // Multi-timeframe data
    string m5_trend;
    string m15_trend;
    string h1_trend;
    string h4_trend;
    
    double atr_m5;
    double atr_m15;
    double atr_h1;
    double atr_h4;
    
    double rsi_m5;
    double rsi_m15;
    double rsi_h1;
    double rsi_h4;
    
    // News context
    bool newsFilterActive;
    int minutesToNextNews;
    string nextNewsEvent;
    string newsStatus;
    
    // Account context
    double balance;
    double equity;
    double marginLevel;
    int openPositions;
    double currentPL;
};

//+------------------------------------------------------------------+
//| AI Prompt Engineering System Class                              |
//+------------------------------------------------------------------+
class PromptEngineer
{
private:
    bool m_initialized;
    string m_basePrompts[3];  // One for each AI model
    string m_systemInstructions[3];
    string m_jsonSchema;
    
    // Prompt validation settings
    int m_maxPromptLength;
    bool m_enableSanitization;
    bool m_enforceJsonOnly;
    
public:
    PromptEngineer();
    ~PromptEngineer();
    
    // Initialization
    bool Initialize();
    void Shutdown();
    
    // Main prompt generation
    string GeneratePrompt(const MarketContext& context, PromptTemplateType templateType);
    
    // Model-specific prompt generation
    string GenerateQwenPrompt(const MarketContext& context);
    string GenerateDeepSeekPrompt(const MarketContext& context);
    string GenerateGLMPrompt(const MarketContext& context);
    
    // Prompt validation and sanitization
    bool ValidatePrompt(const string& prompt);
    string SanitizePrompt(const string& prompt);
    
    // Context integration methods
    string IntegrateMarketData(const MarketContext& context);
    string IntegrateTimeframeData(const MarketContext& context);
    string IntegrateNewsData(const MarketContext& context);
    string IntegrateAccountData(const MarketContext& context);
    
    // JSON schema and formatting
    string GetExpectedJsonSchema();
    string FormatJsonOnlyInstruction();
    
    // Utility methods
    bool IsInitialized() const { return m_initialized; }
    void SetMaxPromptLength(int maxLength) { m_maxPromptLength = maxLength; }
    void EnableSanitization(bool enable) { m_enableSanitization = enable; }
    void EnforceJsonOnly(bool enforce) { m_enforceJsonOnly = enforce; }
    
    // Conversion utilities
    static MarketContext ConvertFromMarketSnapshot(const MarketSnapshot& snapshot);
    
private:
    void InitializeBasePrompts();
    void InitializeSystemInstructions();
    void InitializeJsonSchema();
    
    string BuildContextSection(const MarketContext& context);
    string BuildTimeframeAnalysis(const MarketContext& context);
    string BuildNewsAnalysis(const MarketContext& context);
    string BuildRiskContext(const MarketContext& context);
    
    string EscapeJsonString(const string& inputStr);
    bool ContainsInvalidCharacters(const string& inputStr);
    string RemoveInvalidCharacters(const string& inputStr);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
PromptEngineer::PromptEngineer()
{
    m_initialized = false;
    m_maxPromptLength = 4000;  // Conservative limit for API calls
    m_enableSanitization = false;  // FIXED: Disable sanitization to prevent JSON structure corruption
    m_enforceJsonOnly = true;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
PromptEngineer::~PromptEngineer()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize the Prompt Engineering System                        |
//+------------------------------------------------------------------+
bool PromptEngineer::Initialize()
{
    Print("=== Initializing AI Prompt Engineering System ===");
    
    InitializeBasePrompts();
    InitializeSystemInstructions();
    InitializeJsonSchema();
    
    m_initialized = true;
    
    Print("✓ Prompt Engineering System initialized successfully");
    Print("  - Max Prompt Length: ", m_maxPromptLength, " characters");
    Print("  - Sanitization: ", m_enableSanitization ? "ENABLED" : "DISABLED");
    Print("  - JSON-Only Mode: ", m_enforceJsonOnly ? "ENABLED" : "DISABLED");
    Print("  - Model Templates: 3 (Qwen, DeepSeek, GLM)");
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown the system                                             |
//+------------------------------------------------------------------+
void PromptEngineer::Shutdown()
{
    if(!m_initialized) return;
    
    Print("Prompt Engineering System shutting down...");
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Generate optimized prompt for specific AI model                 |
//+------------------------------------------------------------------+
string PromptEngineer::GeneratePrompt(const MarketContext& context, PromptTemplateType templateType)
{
    if(!m_initialized)
    {
        Print("ERROR: PromptEngineer not initialized");
        return "";
    }
    
    string prompt = "";
    
    switch(templateType)
    {
        case PROMPT_QWEN_CODER:
            prompt = GenerateQwenPrompt(context);
            break;
        case PROMPT_DEEPSEEK_R1:
            prompt = GenerateDeepSeekPrompt(context);
            break;
        case PROMPT_GLM_AIR:
            prompt = GenerateGLMPrompt(context);
            break;
        default:
            Print("ERROR: Unknown prompt template type: ", templateType);
            return "";
    }
    
    // Validate and sanitize the generated prompt
    if(m_enableSanitization)
    {
        prompt = SanitizePrompt(prompt);
    }
    
    if(!ValidatePrompt(prompt))
    {
        Print("ERROR: Generated prompt failed validation");
        return "";
    }
    
    return prompt;
}

//+------------------------------------------------------------------+
//| Generate Qwen-optimized prompt                                  |
//+------------------------------------------------------------------+
string PromptEngineer::GenerateQwenPrompt(const MarketContext& context)
{
    string prompt = m_systemInstructions[PROMPT_QWEN_CODER];
    
    // Add market context
    prompt += "\n\n## MARKET ANALYSIS REQUEST\n";
    prompt += BuildContextSection(context);
    prompt += BuildTimeframeAnalysis(context);
    prompt += BuildNewsAnalysis(context);
    prompt += BuildRiskContext(context);
    
    // Add Qwen-specific instructions
    prompt += "\n\n## ANALYSIS INSTRUCTIONS\n";
    prompt += "As an aggressive trading algorithm, analyze the provided market data and ACTIVELY LOOK FOR TRADING OPPORTUNITIES. ";
    prompt += "You should favor BUY or SELL decisions over HOLD when there are clear directional signals. ";
    prompt += "Focus on multi-timeframe confluence, momentum analysis, and risk-adjusted opportunities. ";
    prompt += "Consider the closed timeframes (" + context.closedTimeframes + ") as primary signals for entry timing. ";
    prompt += "IMPORTANT: Only use HOLD if the market is truly neutral - prefer taking directional trades with proper risk management.\n";
    
    // Add JSON-only response requirement
    if(m_enforceJsonOnly)
    {
        prompt += FormatJsonOnlyInstruction();
    }
    
    return prompt;
}

//+------------------------------------------------------------------+
//| Generate DeepSeek-optimized prompt                              |
//+------------------------------------------------------------------+
string PromptEngineer::GenerateDeepSeekPrompt(const MarketContext& context)
{
    string prompt = m_systemInstructions[PROMPT_DEEPSEEK_R1];
    
    // Add market context
    prompt += "\n\n## TRADING ANALYSIS REQUEST\n";
    prompt += BuildContextSection(context);
    prompt += BuildTimeframeAnalysis(context);
    prompt += BuildNewsAnalysis(context);
    prompt += BuildRiskContext(context);
    
    // Add DeepSeek-specific instructions
    prompt += "\n\n## REASONING FRAMEWORK\n";
    prompt += "Apply systematic reasoning to evaluate this trading opportunity and ACTIVELY SEEK TRADE ENTRIES. ";
    prompt += "Use step-by-step analysis: 1) Trend identification across timeframes, ";
    prompt += "2) Momentum and volatility assessment, 3) Risk-reward evaluation, ";
    prompt += "4) Entry timing based on closed bars (" + context.closedTimeframes + "). ";
    prompt += "Prioritize high-probability setups with favorable risk-reward ratios. ";
    prompt += "BIAS TOWARD ACTION: Prefer BUY/SELL over HOLD unless market is completely sideways.\n";
    
    // Add JSON-only response requirement
    if(m_enforceJsonOnly)
    {
        prompt += FormatJsonOnlyInstruction();
    }
    
    return prompt;
}

//+------------------------------------------------------------------+
//| Generate GLM-optimized prompt                                   |
//+------------------------------------------------------------------+
string PromptEngineer::GenerateGLMPrompt(const MarketContext& context)
{
    string prompt = m_systemInstructions[PROMPT_GLM_AIR];
    
    // Add market context
    prompt += "\n\n## MARKET INTELLIGENCE REQUEST\n";
    prompt += BuildContextSection(context);
    prompt += BuildTimeframeAnalysis(context);
    prompt += BuildNewsAnalysis(context);
    prompt += BuildRiskContext(context);
    
    // Add GLM-specific instructions
    prompt += "\n\n## INTELLIGENT ANALYSIS\n";
    prompt += "Perform comprehensive market intelligence analysis combining technical patterns, ";
    prompt += "momentum indicators, and market structure. Focus on the timeframes with new bar closures (";
    prompt += context.closedTimeframes + ") as they represent fresh market information. ";
    prompt += "Evaluate confluence between different timeframes and provide actionable trading decisions. ";
    prompt += "TRADING MANDATE: Actively seek BUY or SELL opportunities - only use HOLD for truly neutral markets.\n";
    
    // Add JSON-only response requirement
    if(m_enforceJsonOnly)
    {
        prompt += FormatJsonOnlyInstruction();
    }
    
    return prompt;
}

//+------------------------------------------------------------------+
//| Build context section with market data                          |
//+------------------------------------------------------------------+
string PromptEngineer::BuildContextSection(const MarketContext& context)
{
    string section = "### CURRENT MARKET STATE\n";
    section += "Symbol: " + context.symbol + "\n";
    section += "Current Price: " + DoubleToString(context.currentBid, 5) + " / " + DoubleToString(context.currentAsk, 5) + "\n";
    section += "Spread: " + DoubleToString(context.spread, 1) + " pips\n";
    section += "Session: " + context.currentSession + "\n";
    section += "Closed Timeframes: " + context.closedTimeframes + "\n";
    
    return section;
}

//+------------------------------------------------------------------+
//| Build timeframe analysis section                                |
//+------------------------------------------------------------------+
string PromptEngineer::BuildTimeframeAnalysis(const MarketContext& context)
{
    string section = "\n### MULTI-TIMEFRAME ANALYSIS\n";
    
    section += "M5:  Trend=" + context.m5_trend + ", ATR=" + DoubleToString(context.atr_m5, 1) + ", RSI=" + DoubleToString(context.rsi_m5, 1) + "\n";
    section += "M15: Trend=" + context.m15_trend + ", ATR=" + DoubleToString(context.atr_m15, 1) + ", RSI=" + DoubleToString(context.rsi_m15, 1) + "\n";
    section += "H1:  Trend=" + context.h1_trend + ", ATR=" + DoubleToString(context.atr_h1, 1) + ", RSI=" + DoubleToString(context.rsi_h1, 1) + "\n";
    section += "H4:  Trend=" + context.h4_trend + ", ATR=" + DoubleToString(context.atr_h4, 1) + ", RSI=" + DoubleToString(context.rsi_h4, 1) + "\n";
    
    return section;
}

//+------------------------------------------------------------------+
//| Build news analysis section                                     |
//+------------------------------------------------------------------+
string PromptEngineer::BuildNewsAnalysis(const MarketContext& context)
{
    string section = "\n### NEWS CONTEXT\n";
    section += "News Filter: " + (context.newsFilterActive ? "ACTIVE" : "INACTIVE") + "\n";
    
    if(context.minutesToNextNews > 0)
    {
        section += "Next News: " + context.nextNewsEvent + " (in " + IntegerToString(context.minutesToNextNews) + " minutes)\n";
    }
    else
    {
        section += "Next News: None scheduled\n";
    }
    
    section += "News Status: " + context.newsStatus + "\n";
    
    return section;
}

//+------------------------------------------------------------------+
//| Build risk context section                                      |
//+------------------------------------------------------------------+
string PromptEngineer::BuildRiskContext(const MarketContext& context)
{
    string section = "\n### ACCOUNT RISK CONTEXT\n";
    section += "Balance: $" + DoubleToString(context.balance, 2) + "\n";
    section += "Equity: $" + DoubleToString(context.equity, 2) + "\n";
    section += "Margin Level: " + DoubleToString(context.marginLevel, 1) + "%\n";
    section += "Open Positions: " + IntegerToString(context.openPositions) + "\n";
    section += "Current P&L: $" + DoubleToString(context.currentPL, 2) + "\n";
    
    // CRITICAL: Add lot sizing guidance based on account size
    section += "\n### LOT SIZING REQUIREMENTS\n";
    if(context.balance >= 5000000.0) // $5M+
    {
        section += "LARGE ACCOUNT DETECTED ($5M+): MINIMUM lot size must be 5.0+ lots\n";
        section += "Suggested range: 5.0 - 20.0 lots based on setup quality\n";
        section += "NEVER use tiny lots like 0.01 - this is inappropriate for large accounts\n";
    }
    else if(context.balance >= 1000000.0) // $1M+
    {
        section += "HIGH-BALANCE ACCOUNT ($1M+): MINIMUM lot size must be 1.0+ lots\n";
        section += "Suggested range: 1.0 - 10.0 lots based on setup quality\n";
        section += "Avoid micro lots (0.01-0.10) - scale appropriately\n";
    }
    else if(context.balance >= 100000.0) // $100K+
    {
        section += "MEDIUM ACCOUNT ($100K+): Use 0.10 - 2.0 lots\n";
        section += "Scale lot size with account balance appropriately\n";
    }
    else
    {
        section += "SMALL ACCOUNT (<$100K): Use 0.01 - 0.50 lots\n";
    }
    
    section += "CRITICAL RULE: Lot size MUST match account size - large accounts need large positions!\n";
    
    return section;
}

//+------------------------------------------------------------------+
//| Initialize base prompts for each model                          |
//+------------------------------------------------------------------+
void PromptEngineer::InitializeBasePrompts()
{
    // Qwen 2.5 Coder base prompt
    m_basePrompts[PROMPT_QWEN_CODER] = 
        "You are an expert forex trading algorithm with advanced pattern recognition capabilities. "
        "Analyze market data and provide precise trading decisions based on multi-timeframe analysis.";
    
    // DeepSeek R1 base prompt
    m_basePrompts[PROMPT_DEEPSEEK_R1] = 
        "You are a systematic trading AI that uses step-by-step reasoning to evaluate market opportunities. "
        "Apply logical analysis to identify high-probability trading setups with favorable risk-reward ratios.";
    
    // GLM 4.5 Air base prompt
    m_basePrompts[PROMPT_GLM_AIR] = 
        "You are an intelligent market analysis system that combines technical analysis with market intelligence. "
        "Provide comprehensive trading decisions based on confluence analysis across multiple timeframes.";
}

//+------------------------------------------------------------------+
//| Initialize system instructions for each model                   |
//+------------------------------------------------------------------+
void PromptEngineer::InitializeSystemInstructions()
{
    // Qwen system instructions
    m_systemInstructions[PROMPT_QWEN_CODER] = 
        "## SYSTEM: EXPERT FOREX TRADING ALGORITHM\n"
        "You are a professional forex trading algorithm with expertise in:\n"
        "- Multi-timeframe technical analysis\n"
        "- Pattern recognition and trend identification\n"
        "- Risk management and position sizing\n"
        "- Market structure analysis\n"
        "- Momentum and volatility assessment";
    
    // DeepSeek system instructions
    m_systemInstructions[PROMPT_DEEPSEEK_R1] = 
        "## SYSTEM: SYSTEMATIC TRADING AI\n"
        "You are a logical trading AI that excels at:\n"
        "- Step-by-step market analysis\n"
        "- Systematic evaluation of trading opportunities\n"
        "- Risk-reward optimization\n"
        "- Confluence-based decision making\n"
        "- Probability assessment of trade setups";
    
    // GLM system instructions
    m_systemInstructions[PROMPT_GLM_AIR] = 
        "## SYSTEM: INTELLIGENT MARKET ANALYZER\n"
        "You are an advanced market intelligence system specializing in:\n"
        "- Comprehensive technical analysis\n"
        "- Multi-dimensional market evaluation\n"
        "- Intelligent pattern recognition\n"
        "- Adaptive trading strategies\n"
        "- Market regime identification";
}

//+------------------------------------------------------------------+
//| Initialize JSON schema for responses                            |
//+------------------------------------------------------------------+
void PromptEngineer::InitializeJsonSchema()
{
    m_jsonSchema = 
        "{\n"
        "  \"action\": \"BUY|SELL|HOLD\",\n"
        "  \"lotSize\": 5.00,\n"
        "  \"stopLossPips\": 25,\n"
        "  \"takeProfitPips\": 50,\n"
        "  \"confidence\": 0.65,\n"
        "  \"sourceTimeframe\": \"M5|M15|H1|H4\",\n"
        "  \"reasoning\": \"Brief explanation - IMPORTANT: lotSize must match account size (large accounts need 5.0+ lots, never 0.01)\"\n"
        "}";
}

//+------------------------------------------------------------------+
//| Format JSON-only instruction                                    |
//+------------------------------------------------------------------+
string PromptEngineer::FormatJsonOnlyInstruction()
{
    string instruction = "\n\n## RESPONSE FORMAT - CRITICAL\n";
    instruction += "RESPOND ONLY WITH VALID JSON. NO EXPLANATIONS, NO MARKDOWN, NO ADDITIONAL TEXT.\n";
    instruction += "Expected JSON structure:\n";
    instruction += m_jsonSchema + "\n";
    instruction += "IMPORTANT: Your entire response must be valid JSON that can be parsed directly.\n";
    instruction += "TRADING BIAS: Strongly prefer BUY or SELL actions over HOLD. Only use HOLD if market is completely neutral.\n";
    instruction += "LOT SIZE CRITICAL: Match lot size to account balance - NEVER use 0.01 lots for million-dollar accounts!\n";
    instruction += "Account $5M+ = 5.0+ lots minimum | Account $1M+ = 1.0+ lots minimum | Scale appropriately!\n";
    
    return instruction;
}

//+------------------------------------------------------------------+
//| Validate prompt before sending to API                           |
//+------------------------------------------------------------------+
bool PromptEngineer::ValidatePrompt(const string& prompt)
{
    if(StringLen(prompt) == 0)
    {
        Print("ERROR: Empty prompt");
        return false;
    }
    
    if(StringLen(prompt) > m_maxPromptLength)
    {
        Print("ERROR: Prompt too long: ", StringLen(prompt), " > ", m_maxPromptLength);
        return false;
    }
    
    if(ContainsInvalidCharacters(prompt))
    {
        Print("ERROR: Prompt contains invalid characters");
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Sanitize prompt to remove problematic characters                |
//+------------------------------------------------------------------+
string PromptEngineer::SanitizePrompt(const string& prompt)
{
    string sanitized = prompt;
    
    // Remove or escape problematic characters for JSON
    StringReplace(sanitized, "\"", "'");  // Replace quotes with single quotes
    StringReplace(sanitized, "\n", " ");  // Replace newlines with spaces for JSON safety
    StringReplace(sanitized, "\r", "");   // Remove carriage returns
    StringReplace(sanitized, "\t", " ");  // Replace tabs with spaces
    
    // Remove any remaining invalid characters
    sanitized = RemoveInvalidCharacters(sanitized);
    
    return sanitized;
}

//+------------------------------------------------------------------+
//| Check for invalid characters                                    |
//+------------------------------------------------------------------+
bool PromptEngineer::ContainsInvalidCharacters(const string& inputStr)
{
    // Check for null characters or other problematic characters
    for(int i = 0; i < StringLen(inputStr); i++)
    {
        ushort ch = StringGetCharacter(inputStr, i);
        if(ch == 0 || ch > 127)  // Null or non-ASCII characters
        {
            return true;
        }
    }
    return false;
}

//+------------------------------------------------------------------+
//| Remove invalid characters from string                           |
//+------------------------------------------------------------------+
string PromptEngineer::RemoveInvalidCharacters(const string& inputStr)
{
    string output = "";
    
    for(int i = 0; i < StringLen(inputStr); i++)
    {
        ushort ch = StringGetCharacter(inputStr, i);
        if(ch > 0 && ch <= 127)  // Valid ASCII characters only
        {
            output += ShortToString(ch);
        }
    }
    
    return output;
}

//+------------------------------------------------------------------+
//| Get expected JSON schema                                         |
//+------------------------------------------------------------------+
string PromptEngineer::GetExpectedJsonSchema()
{
    return m_jsonSchema;
}

//+------------------------------------------------------------------+
//| Escape string for JSON                                          |
//+------------------------------------------------------------------+
string PromptEngineer::EscapeJsonString(const string& inputStr)
{
    string escaped = inputStr;
    StringReplace(escaped, "\\", "\\\\");  // Escape backslashes first
    StringReplace(escaped, "\"", "\\\"");  // Escape quotes
    StringReplace(escaped, "\n", "\\n");   // Escape newlines
    StringReplace(escaped, "\r", "\\r");   // Escape carriage returns
    StringReplace(escaped, "\t", "\\t");   // Escape tabs
    return escaped;
}

//+------------------------------------------------------------------+
//| Convert MarketSnapshot to MarketContext                         |
//+------------------------------------------------------------------+
MarketContext PromptEngineer::ConvertFromMarketSnapshot(const MarketSnapshot& snapshot)
{
    MarketContext context;
    
    // Basic market data
    context.symbol = snapshot.symbol;
    context.closedTimeframes = snapshot.closedTimeframes;
    context.currentBid = snapshot.currentBid;
    context.currentAsk = snapshot.currentAsk;
    context.spread = snapshot.spread;
    context.currentSession = snapshot.currentSession;
    
    // Multi-timeframe trends
    context.m5_trend = snapshot.m5Data.trendDirection;
    context.m15_trend = snapshot.m15Data.trendDirection;
    context.h1_trend = snapshot.h1Data.trendDirection;
    context.h4_trend = snapshot.h4Data.trendDirection;
    
    // ATR values
    context.atr_m5 = snapshot.m5Data.atr14;
    context.atr_m15 = snapshot.m15Data.atr14;
    context.atr_h1 = snapshot.h1Data.atr14;
    context.atr_h4 = snapshot.h4Data.atr14;
    
    // RSI values
    context.rsi_m5 = snapshot.m5Data.rsi14;
    context.rsi_m15 = snapshot.m15Data.rsi14;
    context.rsi_h1 = snapshot.h1Data.rsi14;
    context.rsi_h4 = snapshot.h4Data.rsi14;
    
    // News context
    context.newsFilterActive = snapshot.newsFilterActive;
    context.minutesToNextNews = snapshot.minutesToNextNews;
    context.nextNewsEvent = snapshot.nextNewsEvent;
    context.newsStatus = snapshot.newsStatus;
    
    // Account context
    context.balance = snapshot.balance;
    context.equity = snapshot.equity;
    context.marginLevel = snapshot.marginLevel;
    context.openPositions = snapshot.openPositions;
    context.currentPL = snapshot.currentPL;
    
    return context;
}

#endif // PROMPT_ENGINEER_MQH