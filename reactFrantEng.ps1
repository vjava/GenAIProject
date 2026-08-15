Write-Host "Creating React Frontend UI..." -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path "frontend/src" | Out-Null

# 1. package.json for frontend
$packageJson = @"
{
  "name": "genai-frontend",
  "private": true,
  "version": "1.0.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build"
  },
  "dependencies": {
    "react": "^18.2.0",
    "react-dom": "^18.2.0"
  },
  "devDependencies": {
    "@types/react": "^18.2.66",
    "@types/react-dom": "^18.2.22",
    "@vitejs/plugin-react": "^4.2.1",
    "vite": "^5.1.6"
  }
}
"@
Set-Content -Path "frontend/package.json" -Value $packageJson

# 2. index.html
$indexHtml = @"
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Enterprise GenAI Platform</title>
  </head>
  <body class="bg-slate-900 text-slate-100">
    <div id="root"></div>
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>
"@
Set-Content -Path "frontend/index.html" -Value $indexHtml

# 3. src/main.jsx
$mainJsx = @"
import React from 'react'
import ReactDOM from 'react-dom/client'
import App from './App.jsx'
import './index.css'

ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
)
"@
Set-Content -Path "frontend/src/main.jsx" -Value $mainJsx

# 4. src/index.css (Tailwind CDN / basic styling)
$indexCss = @"
@tailwind base;
@tailwind components;
@tailwind utilities;

body {
  margin: 0;
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', 'Oxygen', 'Ubuntu', 'Cantarell', 'Fira Sans', 'Droid Sans', 'Helvetica Neue', sans-serif;
}
"@
Set-Content -Path "frontend/src/index.css" -Value $indexCss

# 5. src/App.jsx (Chat UI Component)
$appJsx = @"
import React, { useState } from 'react';

export default function App() {
  const [messages, setMessages] = useState([
    { sender: 'bot', text: 'Hello! I am your Enterprise GenAI Assistant. Ask me anything about your policies, database, or analytics.' }
  ]);
  const [input, setInput] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSend = async (e) => {
    e.preventDefault();
    if (!input.trim() || loading) return;

    const userQuery = input;
    setInput('');
    setMessages(prev => [...prev, { sender: 'user', text: userQuery }]);
    setLoading(true);

    try {
      const response = await fetch('http://localhost:8000/api/v1/chat', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ query: userQuery })
      });
      const data = await response.json();
      
      let botText = data.answer;
      if (data.sources && data.sources.length > 0) {
        botText += `\n\nSources: \${data.sources.join(', ')}`;
      }

      setMessages(prev => [...prev, { sender: 'bot', text: botText, intent: data.intent }]);
    } catch (err) {
      setMessages(prev => [...prev, { sender: 'bot', text: 'Error connecting to backend server.' }]);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="flex flex-col h-screen max-w-4xl mx-auto p-4">
      <header className="py-4 border-b border-slate-700 mb-4 flex justify-between items-center">
        <h1 className="text-xl font-bold text-blue-400">⚡ Enterprise GenAI Platform UI</h1>
        <span className="text-xs bg-green-900 text-green-300 px-2 py-1 rounded">System Online</span>
      </header>

      <div className="flex-1 overflow-y-auto space-y-4 pr-2">
        {messages.map((msg, index) => (
          <div key={index} className={`flex \${msg.sender === 'user' ? 'justify-end' : 'justify-start'}`}>
            <div className={`max-w-xl p-4 rounded-lg whitespace-pre-line \${msg.sender === 'user' ? 'bg-blue-600 text-white' : 'bg-slate-800 border border-slate-700 text-slate-200'}`}>
              {msg.intent && <div className="text-xs font-semibold text-yellow-400 mb-1">Intent: {msg.intent}</div>}
              {msg.text}
            </div>
          </div>
        ))}
        {loading && <div className="text-slate-400 italic">Agent is thinking and analyzing context...</div>}
      </div>

      <form onSubmit={handleSend} className="mt-4 flex gap-2">
        <input
          type="text"
          value={input}
          onChange={(e) => setInput(e.target.value)}
          placeholder="Ask a question about KYC, loans, database counts..."
          className="flex-1 bg-slate-800 border border-slate-700 rounded-lg px-4 py-3 text-white focus:outline-none focus:border-blue-500"
        />
        <button type="submit" className="bg-blue-600 hover:bg-blue-700 px-6 py-3 rounded-lg font-semibold text-white transition">
          Send
        </button>
      </form>
    </div>
  );
}
"@
Set-Content -Path "frontend/src/App.jsx" -Value $appJsx

Write-Host "React Frontend created successfully!" -ForegroundColor Green