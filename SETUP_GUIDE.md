# EnzoTattoo — OCR Fiches Piercing → CRM n8n

Workflow n8n complet pour extraire automatiquement les données clients des fiches piercing et les envoyer dans Airtable CRM.

---

## Architecture du workflow (20 noeuds)

```
📸 Telegram Photo
      ↓
🔍 A une photo?
   ├── NON → ❌ Notif erreur
   └── OUI
        ↓
📂 Extraire File ID
        ↓
🔗 Telegram getFile API
        ↓
🌐 Construire URL Download
        ↓
⬇️ Télécharger Photo (binaire)
        ↓
🔄 Convertir Base64 + Préparer requête Vision
        ↓
👁️ Google Vision OCR (TEXT_DETECTION, fr)
        ↓
📝 Extraire texte + Préparer requête Groq
        ↓
🤖 Groq AI llama3-70b — extraction JSON structuré
        ↓
🧹 Parser + Nettoyer (tél, email, âge, alerte mineur)
        ↓
🔎 Airtable — Chercher doublon (tél OU email)
        ↓
🔄 IF: Doublon?
   ├── OUI → ⚠️ Notif Telegram doublon
   └── NON
        ↓
✅ Airtable — Créer prospect
        ↓
📬 Telegram — Confirmation succès
        ↓
💬 WhatsApp — Message bienvenue + Calendly
        ↓
🔧 Formater données
        ↓
📊 Google Sheets — Log +1 ligne
```

---

## 1. Import du workflow

1. Ouvrir n8n → **Workflows** → **Add Workflow** → **Import from file**
2. Sélectionner `enzo_tattoo_ocr_workflow.json`
3. Cliquer **Import**

---

## 2. Variables n8n (Settings → Variables)

Aller dans **Settings → n8n Variables** et créer ces variables :

| Variable | Valeur | Source |
|---|---|---|
| `TELEGRAM_BOT_TOKEN` | `123456:ABC-DEF...` | BotFather Telegram |
| `GOOGLE_VISION_API_KEY` | `AIzaSy...` | Google Cloud Console |
| `GROQ_API_KEY` | `gsk_...` | console.groq.com |
| `AIRTABLE_BASE_ID` | `appXXXXXXXXXXXXXX` | URL Airtable |
| `AIRTABLE_PAT` | `patXXXX...` | Airtable Settings |
| `WHATSAPP_TOKEN` | `EAAxxxxxxx` | Meta for Developers |
| `WHATSAPP_PHONE_NUMBER_ID` | `1234567890` | Meta for Developers |
| `CALENDLY_URL` | `https://calendly.com/enzotattoo` | Votre Calendly |
| `GOOGLE_SHEETS_ID` | `1BxiMVs0XRA...` | URL Google Sheet |

---

## 3. Credentials n8n

### Telegram Bot
1. **Credentials** → **Add** → **Telegram API**
2. Nom: `EnzoTattoo Telegram Bot`
3. Token: votre Bot Token (obtenu via @BotFather)

### Google Sheets
1. **Credentials** → **Add** → **Google Sheets OAuth2 API**
2. Nom: `EnzoTattoo Google Sheets`
3. Suivre le flux OAuth2 Google

---

## 4. Google Vision API (2 minutes)

1. Aller sur [console.cloud.google.com](https://console.cloud.google.com)
2. Créer un projet ou sélectionner un existant
3. **APIs & Services** → **Library** → chercher "Cloud Vision API" → **Enable**
4. **APIs & Services** → **Credentials** → **Create Credentials** → **API Key**
5. Copier la clé → variable `GOOGLE_VISION_API_KEY`
6. Optionnel : restreindre la clé à l'API Cloud Vision

**Quota gratuit : 1 000 images/mois** — suffisant pour 100+ fiches.

---

## 5. Groq API (gratuit)

1. Aller sur [console.groq.com](https://console.groq.com)
2. Créer un compte → **API Keys** → **Create API Key**
3. Copier → variable `GROQ_API_KEY`

**Modèle utilisé : `llama3-70b-8192`** — rapide et précis pour l'extraction de données françaises.

---

## 6. Airtable CRM

### Créer la base
1. Nouvelle base → nom: `CRM_EnzoTattoo`
2. Table: `Prospects`

### Colonnes requises
| Nom colonne | Type |
|---|---|
| Prénom | Single line text |
| Nom | Single line text |
| Téléphone | Phone number |
| Email | Email |
| Âge | Number |
| Adresse | Long text |
| Date Extraction | Date |
| Source | Single line text |
| Statut | Single select (Nouveau, Contacté, RDV, Client) |
| Alerte Mineur | Checkbox |
| OCR Brut | Long text |
| Type Téléphone | Single line text |

### Token d'accès
1. [airtable.com/account](https://airtable.com/account) → **API** → **Personal Access Tokens**
2. Créer token avec scopes: `data.records:read`, `data.records:write`
3. Ajouter votre base → Copier → variable `AIRTABLE_PAT`

### Base ID
- Ouvrir votre base Airtable → URL: `https://airtable.com/appXXXXXXXX/...`
- L'ID commence par `app` → variable `AIRTABLE_BASE_ID`

---

## 7. WhatsApp Meta API

1. [developers.facebook.com](https://developers.facebook.com) → **My Apps** → **Create App**
2. Type: **Business** → ajouter produit **WhatsApp**
3. **WhatsApp → Getting Started**:
   - Copier le **Temporary access token** → `WHATSAPP_TOKEN`
   - Copier le **Phone number ID** → `WHATSAPP_PHONE_NUMBER_ID`
4. Pour la production: configurer un numéro de téléphone WhatsApp Business

---

## 8. Google Sheets (log)

1. Créer Google Sheet nommé `CRM_EnzoTattoo`
2. Créer une feuille nommée `Logs OCR`
3. Ligne 1 (en-têtes): `Date | Prénom | Nom | Téléphone | Email | Âge | Adresse | Alerte Mineur | Source | Statut Airtable | OCR Preview | Envoyé par`
4. Copier l'ID depuis l'URL: `https://docs.google.com/spreadsheets/d/ID_ICI/edit`
5. → variable `GOOGLE_SHEETS_ID`

---

## 9. Test du workflow

### Test avec IMG_6886.jpeg
1. Envoyer la photo à votre bot Telegram
2. Observer les logs n8n (executions)
3. Vérifier dans Airtable l'entrée créée

### Résultat attendu
```json
{
  "prenom": "Juline",
  "nom": "Duber",
  "telephone": "0693958686",
  "email": "juline.duber@gmail.com",
  "age": 17,
  "adresse": "12 rue des Lilas, 45400 Fleury-les-Aubrais",
  "date_extraction": "2026-03-22",
  "source": "fiche_piercing",
  "alerte_mineur": true
}
```

---

## 10. Gestion des erreurs

| Situation | Comportement |
|---|---|
| Pas de photo | Notif Telegram explicite |
| Vision API échec | Retry ×3 (3s, 6s, 9s), puis erreur n8n |
| Groq API échec | Retry ×2 (2s, 4s), puis erreur n8n |
| Doublon détecté | Notif Telegram, pas d'ajout Airtable |
| WhatsApp échec | `continueOnFail=true` → workflow continue |
| Mineur (<18 ans) | Champ `alerte_mineur: true` + mention dans notif |

---

## 11. Activation

1. Configurer toutes les credentials et variables
2. Tester avec une exécution manuelle
3. Activer le workflow avec le toggle en haut à droite
4. Le webhook Telegram sera actif automatiquement

---

## Coûts

| Service | Coût |
|---|---|
| Google Vision API | **Gratuit** 1 000 img/mois |
| Groq API | **Gratuit** (rate limits généreux) |
| Airtable | **Gratuit** jusqu'à 1 200 enregistrements |
| n8n | **Gratuit** si self-hosted |
| Telegram Bot | **Gratuit** |
| WhatsApp Meta API | **Gratuit** 1 000 conversations/mois |

**Total pour 100 fiches/mois : 0 €**
