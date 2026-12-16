import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { BrowserRouter } from 'react-router-dom'
import App from './App.jsx'
import './styles/clay.css'
import './styles/motion.css'
import { initGlobalScrollReveal } from './motion'
import { I18nProvider } from './i18n'
import { UniversityProvider } from './university'

initGlobalScrollReveal()

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <BrowserRouter>
      <UniversityProvider>
        <I18nProvider>
          <App />
        </I18nProvider>
      </UniversityProvider>
    </BrowserRouter>
  </StrictMode>
)