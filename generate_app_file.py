import os

app_code = """import React, { useState } from 'react';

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
        botText += String.fromCharCode(10) + String.fromCharCode(10) + 'Sources: ' + data.sources.join(', ');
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
        <h1 className="text-xl font-bold text-blue-400">? Enterprise GenAI Platform UI</h1>
        <span className="text-xs bg-green-900 text-green-300 px-2 py-1 rounded">System Online</span>
      </header>

      <div className="flex-1 overflow-y-auto space-y-4 pr-2">
        {messages.map((msg, index) => {
          const isUser = msg.sender === 'user';
          const rowAlign = isUser ? 'flex justify-end' : 'flex justify-start';
          const bubbleStyle = isUser 
            ? 'max-w-xl p-4 rounded-lg whitespace-pre-line bg-blue-600 text-white' 
            : 'max-w-xl p-4 rounded-lg whitespace-pre-line bg-slate-800 border border-slate-700 text-slate-200';

          return (
            <div key={index} className={rowAlign}>
              <div className={bubbleStyle}>
                {msg.intent && <div className="text-xs font-semibold text-yellow-400 mb-1">Intent: {msg.intent}</div>}
                {msg.text}
              </div>
            </div>
          );
        })}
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
"""

os.makedirs("frontend/src", exist_ok=True)
with open("frontend/src/App.jsx", "w", encoding="utf-8") as f:
    f.write(app_code)

print("SUCCESS: App.jsx generated successfully via architecture script!")
