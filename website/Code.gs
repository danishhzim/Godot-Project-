/**
 * Mandarin Conquest — UAT Feedback Google Sheets Webhook
 *
 * Setup:
 * 1. Create a blank Google Sheet (e.g. "Mandarin Conquest UAT Responses").
 * 2. Open Extensions -> Apps Script, delete any default code, and paste this file.
 * 3. Click Save, then Deploy -> New deployment -> Web app.
 *    - Execute as: Me
 *    - Who has access: Anyone
 * 4. Copy the Web App URL and paste it into GOOGLE_SCRIPT_URL inside index.html.
 */

const COLUMNS = [
  "timestamp_my",
  "mandarin_level",
  "phone_model",
  "login_method",
  "func_1_install",
  "func_2_cutout",
  "func_3_map",
  "func_4_campfire",
  "func_5_combat",
  "func_6_powers",
  "func_7_codex",
  "func_8_hanzi",
  "likert_1_readability",
  "likert_2_visual_audio",
  "likert_3_navigation",
  "likert_4_controls",
  "likert_5_campfire_loop",
  "likert_6_pacing",
  "likert_7_progression",
  "likert_8_pronunciation",
  "likert_9_retention",
  "likert_10_satisfaction",
  "overall_stars",
  "open_favorite",
  "open_bugs_suggestions"
];

function doPost(e) {
  try {
    const sheet = SpreadsheetApp.getActiveSpreadsheet().getActiveSheet();

    // Auto-create formatted header row on first submission
    if (sheet.getLastRow() === 0) {
      sheet.appendRow(COLUMNS);
      sheet.getRange(1, 1, 1, COLUMNS.length)
        .setFontWeight("bold")
        .setBackground("#14221D")
        .setFontColor("#FFD966");
      sheet.setFrozenRows(1);
    }

    const raw = (e && e.postData && e.postData.contents) ? e.postData.contents : "{}";
    const data = JSON.parse(raw);

    const timestampMY = Utilities.formatDate(new Date(), "Asia/Kuala_Lumpur", "yyyy-MM-dd HH:mm:ss");
    const row = COLUMNS.map(function (key) {
      if (key === "timestamp_my") return timestampMY;
      return data[key] !== undefined && data[key] !== null ? data[key] : "";
    });

    sheet.appendRow(row);

    return ContentService
      .createTextOutput(JSON.stringify({ status: "ok" }))
      .setMimeType(ContentService.MimeType.JSON);
  } catch (err) {
    return ContentService
      .createTextOutput(JSON.stringify({ status: "error", message: String(err) }))
      .setMimeType(ContentService.MimeType.JSON);
  }
}

function doGet() {
  return ContentService
    .createTextOutput("Mandarin Conquest UAT Webhook is active.")
    .setMimeType(ContentService.MimeType.TEXT);
}
