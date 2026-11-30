# Mandarin Conquest Website — 5-Step Quick Deploy Guide

1. **Connect Google Sheets (for live Excel/CSV responses):**
   - Create a blank Google Sheet (`Mandarin Conquest UAT Responses`).
   - Click **Extensions → Apps Script**, paste `Code.gs`, and Save.
   - Click **Deploy → New deployment → Web app** (`Execute as: Me`, `Who has access: Anyone`) and copy the **Web App URL**.
2. **Paste your links into `index.html`:**
   - Replace `GOOGLE_SCRIPT_URL` with your Google Apps Script Web App URL.
   - Upload `MandarinConquest_v1.0.apk` to **Google Drive** (Share → Anyone with link) or **GitHub Releases**, and paste the link into `APK_DOWNLOAD_URL`.
3. **Publish Free in 10 Seconds (Netlify Drop):**
   - Go to [https://app.netlify.com/drop](https://app.netlify.com/drop) and drag-and-drop this entire `website` folder.
   - *(Or push this `website` folder to GitHub Pages!)*
4. **Test Deep-Link:**
   - Open `https://<your-site>/#feedback` on your phone to confirm it jumps straight to the **UAT Feedback** scroll and appends a row to your Google Sheet.
5. **Export to Excel Anytime:**
   - In Google Sheets: **File → Download → Microsoft Excel (.xlsx)**.
