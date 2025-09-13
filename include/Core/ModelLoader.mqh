//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                                   ModelLoader.mqh |
//|                  Dynamic Model Loading and Selection System       |
//+------------------------------------------------------------------+
#property copyright "AI Trading Engine"
#property version   "1.00"
#property strict

//+------------------------------------------------------------------+
//| Available Model Information Structure                           |
//+------------------------------------------------------------------+
struct AvailableModel
{
    string id;                  // Full model ID (e.g., "models/gemini-2.5-flash")
    string shortName;           // Short name (e.g., "gemini-2.5-flash")  
    string displayName;         // Human readable name
    string description;         // Model description
    bool isSupported;           // Whether model supports generateContent
    datetime lastChecked;       // When model was last verified
};

//+------------------------------------------------------------------+
//| Model Loader Class                                              |
//+------------------------------------------------------------------+
class ModelLoader
{
private:
    AvailableModel m_models[];
    int m_modelCount;
    bool m_modelsLoaded;
    string m_apiKey;
    string m_logPrefix;
    datetime m_lastLoadTime;
    int m_cacheValidityHours;
    
public:
    ModelLoader() 
    { 
        m_modelCount = 0;
        m_modelsLoaded = false;
        m_logPrefix = "🔧 [MODEL LOADER] ";
        m_lastLoadTime = 0;
        m_cacheValidityHours = 24; // Cache models for 24 hours
    }
    
    ~ModelLoader()
    {
        ArrayFree(m_models);
    }
    
    //+------------------------------------------------------------------+
    //| Load available models from Google AI API                        |
    //+------------------------------------------------------------------+
    bool LoadAvailableModels(string apiKey)
    {
        if(StringLen(apiKey) == 0)
        {
            Print(m_logPrefix, "❌ No API key provided for model loading");
            return false;
        }
        
        // Check if we have cached models that are still valid
        if(m_modelsLoaded && (GetTickCount() - m_lastLoadTime) < (m_cacheValidityHours * 3600000))
        {
            Print(m_logPrefix, "✅ Using cached models (", m_modelCount, " models available)");
            return true;
        }
        
        m_apiKey = apiKey;
        
        Print(m_logPrefix, "📥 Loading available Google AI models...");
        
        string url = "https://generativelanguage.googleapis.com/v1beta/models";
        string headers = "Content-Type: application/json\r\n";
        headers += "x-goog-api-key: " + apiKey + "\r\n";
        
        char result[];
        string resultHeaders;
        char postData[];
        
        int httpResult = WebRequest(
            "GET",
            url + "?key=" + apiKey,
            headers,
            15000, // 15 second timeout
            postData,
            result,
            resultHeaders
        );
        
        if(httpResult != 200)
        {
            Print(m_logPrefix, "❌ Failed to load models, HTTP code: ", httpResult);
            return false;
        }
        
        string response = CharArrayToString(result);
        if(StringLen(response) == 0)
        {
            Print(m_logPrefix, "❌ Empty response when loading models");
            return false;
        }
        
        Print(m_logPrefix, "📋 Parsing available models from API response...");
        
        bool parseResult = ParseModelsFromResponse(response);
        if(parseResult)
        {
            m_modelsLoaded = true;
            m_lastLoadTime = GetTickCount();
            Print(m_logPrefix, "✅ Successfully loaded ", m_modelCount, " models");
            DisplayAvailableModels();
        }
        else
        {
            Print(m_logPrefix, "❌ Failed to parse models from API response");
        }
        
        return parseResult;
    }
    
    //+------------------------------------------------------------------+
    //| Parse models from Google AI API response                        |
    //+------------------------------------------------------------------+
    bool ParseModelsFromResponse(string response)
    {
        ArrayFree(m_models);
        m_modelCount = 0;
        
        // Find all models in the response
        int searchPos = 0;
        int modelIndex = 0;
        
        while((searchPos = StringFind(response, "\"name\":", searchPos)) >= 0)
        {
            // Extract model name
            int nameStart = StringFind(response, "\"", searchPos + 7);
            int nameEnd = StringFind(response, "\"", nameStart + 1);
            
            if(nameStart < 0 || nameEnd < 0)
            {
                searchPos = nameEnd + 1;
                continue;
            }
            
            string fullModelName = StringSubstr(response, nameStart + 1, nameEnd - nameStart - 1);
            
            // Only include models that start with "models/"
            if(StringFind(fullModelName, "models/") != 0)
            {
                searchPos = nameEnd + 1;
                continue;
            }
            
            // Resize array to accommodate new model
            ArrayResize(m_models, modelIndex + 1);
            
            // Extract short name (remove "models/" prefix)
            string shortName = StringSubstr(fullModelName, 7);
            
            // Fill model information
            m_models[modelIndex].id = fullModelName;
            m_models[modelIndex].shortName = shortName;
            m_models[modelIndex].displayName = GenerateDisplayName(shortName);
            m_models[modelIndex].description = ExtractModelDescription(response, searchPos);
            m_models[modelIndex].isSupported = IsModelSupported(shortName);
            m_models[modelIndex].lastChecked = TimeGMT();
            
            modelIndex++;
            searchPos = nameEnd + 1;
        }
        
        m_modelCount = modelIndex;
        
        Print(m_logPrefix, "📊 Parsed ", m_modelCount, " total models");
        
        // Filter and count supported models
        int supportedCount = 0;
        for(int i = 0; i < m_modelCount; i++)
        {
            if(m_models[i].isSupported)
                supportedCount++;
        }
        
        Print(m_logPrefix, "✅ ", supportedCount, " models support generateContent");
        
        return m_modelCount > 0;
    }
    
    //+------------------------------------------------------------------+
    //| Generate human-readable display name from model ID              |
    //+------------------------------------------------------------------+
    string GenerateDisplayName(string shortName)
    {
        string displayName = shortName;
        
        // Convert to more readable format
        StringReplace(displayName, "-", " ");
        StringReplace(displayName, "gemini", "Gemini");
        StringReplace(displayName, "flash", "Flash");
        StringReplace(displayName, "pro", "Pro");
        StringReplace(displayName, "preview", "Preview");
        StringReplace(displayName, "exp", "Experimental");
        StringReplace(displayName, "thinking", "Thinking");
        
        return displayName;
    }
    
    //+------------------------------------------------------------------+
    //| Extract model description from API response                     |
    //+------------------------------------------------------------------+
    string ExtractModelDescription(string response, int searchStartPos)
    {
        // Look for description field near the model name
        int descPos = StringFind(response, "\"description\":", searchStartPos);
        if(descPos >= 0 && descPos < searchStartPos + 500) // Within reasonable distance
        {
            int descStart = StringFind(response, "\"", descPos + 14);
            int descEnd = StringFind(response, "\"", descStart + 1);
            
            if(descStart >= 0 && descEnd > descStart)
            {
                return StringSubstr(response, descStart + 1, descEnd - descStart - 1);
            }
        }
        
        return "Google AI Model";
    }
    
    //+------------------------------------------------------------------+
    //| Check if model supports generateContent endpoint                 |
    //+------------------------------------------------------------------+
    bool IsModelSupported(string shortName)
    {
        // Most Gemini models support generateContent
        if(StringFind(shortName, "gemini") >= 0)
            return true;
        
        // Add other supported model patterns here
        return false;
    }
    
    //+------------------------------------------------------------------+
    //| Display available models for user selection                     |
    //+------------------------------------------------------------------+
    void DisplayAvailableModels()
    {
        Print(m_logPrefix, "============================================");
        Print(m_logPrefix, "📋 AVAILABLE GOOGLE AI MODELS FOR SELECTION");
        Print(m_logPrefix, "============================================");
        
        int displayCount = 0;
        for(int i = 0; i < m_modelCount; i++)
        {
            if(m_models[i].isSupported)
            {
                displayCount++;
                Print(m_logPrefix, StringFormat("  %2d. %s", displayCount, m_models[i].shortName));
                Print(m_logPrefix, StringFormat("      └─ %s", m_models[i].displayName));
            }
        }
        
        Print(m_logPrefix, "============================================");
        Print(m_logPrefix, "💡 COPY any model name above to your EA settings:");
        Print(m_logPrefix, "   Parameter: PrimaryModel = \"[model-name]\"");
        Print(m_logPrefix, "   Example: PrimaryModel = \"gemini-2.5-flash\"");
        Print(m_logPrefix, "============================================");
    }
    
    //+------------------------------------------------------------------+
    //| Get model by short name                                         |
    //+------------------------------------------------------------------+
    bool GetModelByName(string modelName, AvailableModel& model)
    {
        if(!m_modelsLoaded)
        {
            Print(m_logPrefix, "⚠️ Models not loaded yet, call LoadAvailableModels first");
            return false;
        }
        
        for(int i = 0; i < m_modelCount; i++)
        {
            if(StringCompare(m_models[i].shortName, modelName, false) == 0)
            {
                model = m_models[i];
                return true;
            }
        }
        
        return false;
    }
    
    //+------------------------------------------------------------------+
    //| Validate if a model name is available and supported             |
    //+------------------------------------------------------------------+
    bool ValidateModelName(string modelName)
    {
        if(!m_modelsLoaded)
        {
            Print(m_logPrefix, "⚠️ Cannot validate model - models not loaded");
            return false;
        }
        
        AvailableModel model;
        bool found = GetModelByName(modelName, model);
        
        if(!found)
        {
            Print(m_logPrefix, "❌ Model '", modelName, "' not found in available models");
            Print(m_logPrefix, "💡 Use DisplayAvailableModels() to see valid options");
            return false;
        }
        
        if(!model.isSupported)
        {
            Print(m_logPrefix, "❌ Model '", modelName, "' found but not supported for generateContent");
            return false;
        }
        
        Print(m_logPrefix, "✅ Model '", modelName, "' is valid and supported");
        return true;
    }
    
    //+------------------------------------------------------------------+
    //| Get full model ID for API calls                                 |
    //+------------------------------------------------------------------+
    string GetFullModelId(string shortName)
    {
        AvailableModel model;
        if(GetModelByName(shortName, model))
        {
            return model.id;
        }
        
        // Fallback: construct ID manually
        return "models/" + shortName;
    }
    
    //+------------------------------------------------------------------+
    //| Get supported model suggestions based on use case               |
    //+------------------------------------------------------------------+
    string GetModelSuggestions(string useCase = "trading")
    {
        if(!m_modelsLoaded)
            return "Models not loaded";
        
        string suggestions = "";
        int count = 0;
        
        // Prioritize certain models for trading
        string preferredModels[] = {
            "gemini-2.5-flash",
            "gemini-2.0-flash-exp", 
            "gemini-1.5-flash",
            "gemini-1.5-pro",
            "gemini-2.5-pro"
        };
        
        for(int p = 0; p < ArraySize(preferredModels); p++)
        {
            for(int i = 0; i < m_modelCount; i++)
            {
                if(m_models[i].isSupported && 
                   StringFind(m_models[i].shortName, preferredModels[p]) >= 0)
                {
                    if(count > 0) suggestions += ", ";
                    suggestions += m_models[i].shortName;
                    count++;
                    if(count >= 3) break; // Limit to top 3 suggestions
                }
            }
            if(count >= 3) break;
        }
        
        return suggestions;
    }
    
    //+------------------------------------------------------------------+
    //| Refresh model cache                                             |
    //+------------------------------------------------------------------+
    bool RefreshModels(string apiKey)
    {
        m_modelsLoaded = false;
        m_lastLoadTime = 0;
        return LoadAvailableModels(apiKey);
    }
    
    // Getters
    int GetModelCount() { return m_modelCount; }
    bool IsLoaded() { return m_modelsLoaded; }
    datetime GetLastLoadTime() { return m_lastLoadTime; }
};