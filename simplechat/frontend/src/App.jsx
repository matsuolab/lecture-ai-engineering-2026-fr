// frontend/src/App.jsx
import React, { useState, useEffect, useRef } from 'react';
import { Amplify } from 'aws-amplify';
import { fetchAuthSession } from 'aws-amplify/auth';
import { Authenticator } from '@aws-amplify/ui-react';
import '@aws-amplify/ui-react/styles.css';
import axios from 'axios';
import './App.css';

// Charger la configuration.
const loadConfig = () => {
  // Lire la configuration depuis l’objet window.
  if (window.REACT_APP_CONFIG) {
    return {
      apiEndpoint: window.REACT_APP_CONFIG.apiEndpoint,
      userPoolId: window.REACT_APP_CONFIG.userPoolId,
      userPoolClientId: window.REACT_APP_CONFIG.userPoolClientId,
      region: window.REACT_APP_CONFIG.region,
    };
  }

  // Pour le développement local, définissez les variables VITE_ dans frontend/.env.local.
  return {
    apiEndpoint: import.meta.env.VITE_API_ENDPOINT || 'YOUR_API_ENDPOINT',
    userPoolId: import.meta.env.VITE_USER_POOL_ID || 'YOUR_USER_POOL_ID',
    userPoolClientId: import.meta.env.VITE_USER_POOL_CLIENT_ID || 'YOUR_USER_POOL_CLIENT_ID',
    region: import.meta.env.VITE_REGION || 'us-east-1',
  };
};

// Lire la configuration.
const config = loadConfig();

// Configurer Amplify. La région fait partie de userPoolId.
Amplify.configure({
  Auth: {
    Cognito: {
      userPoolId: config.userPoolId,
      userPoolClientId: config.userPoolClientId,
      loginWith: { email: true },
    },
  },
});

// Définir le composant ChatInterface.
function ChatInterface({ signOut, user }) {
  const [messages, setMessages] = useState([]);
  const [input, setInput] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const messagesEndRef = useRef(null);

  // Faire défiler automatiquement à l’ajout de messages.
  useEffect(() => {
    scrollToBottom();
  }, [messages]);

  const scrollToBottom = () => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  };

  // Envoyer un message de chat.
  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!input.trim()) return;

    const userMessage = input;
    setInput('');
    setMessages(prev => [...prev, { role: 'user', content: userMessage }]);
    setLoading(true);
    setError(null);

    try {
      // Récupérer le jeton d’authentification.
      const { tokens } = await fetchAuthSession();
      const idToken = tokens?.idToken?.toString();
      if (!idToken) {
        throw new Error('Votre session a expiré. Reconnectez-vous.');
      }

      const response = await axios.post(config.apiEndpoint, {
        message: userMessage,
        conversationHistory: messages
      }, {
        headers: {
          'Authorization': idToken,
          'Content-Type': 'application/json'
        }
      });

      if (response.data.success) {
        setMessages(prev => [...prev, { role: 'assistant', content: response.data.response }]);
      } else {
        setError('Impossible d’obtenir une réponse');
      }
    } catch (err) {
      console.error("API Error:", err);
      setError(`Une erreur est survenue: ${err.message}`);
    } finally {
      setLoading(false);
    }
  };

  // Effacer la conversation
  const clearConversation = () => {
    setMessages([]);
  };

  return (
    <div className="App">
      <header className="App-header">
        <h1>Chat avec Bedrock</h1>
        <div className="header-buttons">
          <button className="clear-button" onClick={clearConversation}>
            Effacer la conversation
          </button>
          <button className="logout-button" onClick={signOut}>
            Se déconnecter ({user?.signInDetails?.loginId ?? user?.username})
          </button>
        </div>
      </header>

      <main className="chat-container">
        <div className="messages-container">
          {messages.length === 0 ? (
            <div className="welcome-message">
              <h2>Bienvenue dans le chat Bedrock</h2>
              <p>Posez une question pour commencer.</p>
            </div>
          ) : (
            messages.map((msg, index) => (
              <div key={index} className={`message ${msg.role}`}>
                <div className="message-content">
                  {msg.content.split('\n').map((line, i) => (
                    <p key={i}>{line}</p>
                  ))}
                </div>
              </div>
            ))
          )}

          {loading && (
            <div className="message assistant loading">
              <div className="typing-indicator">
                <span></span>
                <span></span>
                <span></span>
              </div>
            </div>
          )}

          {error && (
            <div className="error-message">
              {error}
            </div>
          )}

          <div ref={messagesEndRef} />
        </div>

        <form onSubmit={handleSubmit} className="input-form">
          <textarea
            value={input}
            onChange={(e) => setInput(e.target.value)}
            placeholder="Écrivez un message…"
            disabled={loading}
            onKeyDown={(e) => {
              if (e.key === 'Enter' && !e.shiftKey) {
                e.preventDefault();
                handleSubmit(e);
              }
            }}
          />
          <button type="submit" disabled={loading || !input.trim()}>
            Envoyer
          </button>
        </form>
      </main>

      <footer>
        <p>Powered by Amazon Bedrock</p>
      </footer>
    </div>
  );
}

function App() {
  return (
    // Masquer l’onglet Create Account, car Cognito désactive l’inscription autonome.
    // Seules les adresses présentes dans allowed_emails dans terraform.tfvars peuvent se connecter.
    <Authenticator hideSignUp>
      {({ signOut, user }) => (
        <ChatInterface signOut={signOut} user={user} />
      )}
    </Authenticator>
  );
}

export default App;
