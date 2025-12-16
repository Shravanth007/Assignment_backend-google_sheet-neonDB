const API_ENDPOINT = 'YOUR_API_ENDPOINT_HERE'; // e.g., https://your-api.com/register-student
const SHEET_NAME = 'Sheet1';
const STATUS_COLUMN = 7; // Column G for status
const LAST_PROCESSED_ROW_KEY = 'lastProcessedRow';
function onOpen() {
  const ui = SpreadsheetApp.getUi();
  ui.createMenu('🎓 Student Registration')
    .addItem('✅ Validate All Rows', 'validateAllRows')
    .addItem('🔄 Process New Registrations', 'processNewRegistrations')
    .addItem('📊 Show Statistics', 'showStatistics')
    .addItem('⚙️ Install Auto Trigger', 'installTriggers')
    .addToUi();
}
function installTriggers() {
  const triggers = ScriptApp.getProjectTriggers();
  triggers.forEach(trigger => ScriptApp.deleteTrigger(trigger));
  ScriptApp.newTrigger('processNewRegistrations')
    .timeBased()
    .everyMinutes(5)
    .create();
  ScriptApp.newTrigger('onEdit')
    .forSpreadsheet(SpreadsheetApp.getActive())
    .onEdit()
    .create();
  SpreadsheetApp.getUi().alert('✅ Triggers installed successfully!\n\nAuto-registration will run every 5 minutes.');
}
function validateStudentData(row) {
  const errors = [];
  if (!row.student_name || row.student_name.trim() === '') {
    errors.push('Student name is required');
  }
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  if (!row.email || !emailRegex.test(row.email)) {
    errors.push('Valid email is required');
  }
  const validDepts = ['CS', 'IT', 'ECE', 'ME', 'CE', 'Computer Science', 'Information Technology'];
  if (!row.dept || !validDepts.includes(row.dept)) {
    errors.push('Valid department is required');
  }
  const year = parseInt(row.year);
  if (isNaN(year) || year < 1 || year > 4) {
    errors.push('Year must be between 1 and 4');
  }
  if (!row.course || row.course.trim() === '') {
    errors.push('Course is required');
  }
  const validGrades = ['A+', 'A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'C-', 'D', 'F'];
  if (!row.grade || !validGrades.includes(row.grade.toUpperCase())) {
    errors.push('Valid grade is required (A+ to F)');
  }
  return {
    valid: errors.length === 0,
    errors: errors
  };
}
function normalizeStudentData(row) {
  const deptMap = {
    'computer science': 'CS',
    'compsci': 'CS',
    'information technology': 'IT',
    'information tech': 'IT',
    'electronics': 'ECE',
    'mechanical': 'ME',
    'civil': 'CE'
  };
  const deptLower = row.dept.toLowerCase();
  row.dept = deptMap[deptLower] || row.dept.toUpperCase();
  const yearMap = {
    'first': '1', '1st': '1', 'one': '1',
    'second': '2', '2nd': '2', 'two': '2',
    'third': '3', '3rd': '3', 'three': '3',
    'fourth': '4', '4th': '4', 'four': '4'
  };
  const yearLower = row.year.toString().toLowerCase();
  row.year = yearMap[yearLower] || row.year;
  row.email = row.email.toLowerCase().trim();
  row.student_name = row.student_name.trim();
  row.grade = row.grade.toUpperCase().trim();
  return row;
}
function validateAllRows() {
  const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(SHEET_NAME);
  const lastRow = sheet.getLastRow();
  if (lastRow <= 1) {
    SpreadsheetApp.getUi().alert('No data to validate');
    return;
  }
  let validCount = 0;
  let invalidCount = 0;
  const data = sheet.getRange(2, 1, lastRow - 1, 6).getValues();
  const statusRange = sheet.getRange(2, STATUS_COLUMN, lastRow - 1, 1);
  const statusValues = [];
  data.forEach((row, index) => {
    const studentData = {
      student_name: row[0],
      email: row[1],
      dept: row[2],
      year: row[3],
      course: row[4],
      grade: row[5]
    };
    if (!studentData.student_name && !studentData.email) {
      statusValues.push(['⚪ Empty']);
      return;
    }
    const validation = validateStudentData(studentData);
    if (validation.valid) {
      statusValues.push(['✅ Valid']);
      validCount++;
    } else {
      statusValues.push(['❌ ' + validation.errors[0]]);
      invalidCount++;
    }
  });
  statusRange.setValues(statusValues);
  SpreadsheetApp.getUi().alert(
    `Validation Complete!\n\n` +
    `✅ Valid: ${validCount}\n` +
    `❌ Invalid: ${invalidCount}\n` +
    `⚪ Empty: ${data.length - validCount - invalidCount}`
  );
}
function processNewRegistrations() {
  const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(SHEET_NAME);
  const lastRow = sheet.getLastRow();
  if (lastRow <= 1) {
    return; // No data to process
  }
  const props = PropertiesService.getScriptProperties();
  const lastProcessedRow = parseInt(props.getProperty(LAST_PROCESSED_ROW_KEY) || '1');
  if (lastProcessedRow >= lastRow) {
    return; // No new rows
  }
  const newRows = lastRow - lastProcessedRow;
  const data = sheet.getRange(lastProcessedRow + 1, 1, newRows, 6).getValues();
  const statusRange = sheet.getRange(lastProcessedRow + 1, STATUS_COLUMN, newRows, 1);
  let processedCount = 0;
  let errorCount = 0;
  data.forEach((row, index) => {
    const studentData = {
      student_name: row[0],
      email: row[1],
      dept: row[2],
      year: row[3],
      course: row[4],
      grade: row[5]
    };
    if (!studentData.student_name && !studentData.email) {
      statusRange.getCell(index + 1, 1).setValue('⚪ Empty');
      return;
    }
    const validation = validateStudentData(studentData);
    if (!validation.valid) {
      statusRange.getCell(index + 1, 1).setValue('❌ ' + validation.errors[0]);
      errorCount++;
      return;
    }
    const normalizedData = normalizeStudentData(studentData);
    try {
      const result = registerStudentToDatabase(normalizedData);
      if (result.success) {
        statusRange.getCell(index + 1, 1).setValue('✅ Registered');
        processedCount++;
      } else {
        statusRange.getCell(index + 1, 1).setValue('❌ ' + result.error);
        errorCount++;
      }
    } catch (error) {
      statusRange.getCell(index + 1, 1).setValue('❌ Error: ' + error.message);
      errorCount++;
    }
  });
  props.setProperty(LAST_PROCESSED_ROW_KEY, lastRow.toString());
  if (processedCount > 0 || errorCount > 0) {
    sendNotificationEmail(processedCount, errorCount);
  }
}
function registerStudentToDatabase(studentData) {
  try {
    if (API_ENDPOINT && API_ENDPOINT !== 'YOUR_API_ENDPOINT_HERE') {
      const options = {
        'method': 'post',
        'contentType': 'application/json',
        'payload': JSON.stringify(studentData),
        'muteHttpExceptions': true
      };
      const response = UrlFetchApp.fetch(API_ENDPOINT, options);
      const responseCode = response.getResponseCode();
      const responseData = JSON.parse(response.getContentText());
      if (responseCode === 200 || responseCode === 201) {
        return { success: true };
      } else {
        return { success: false, error: responseData.error || 'Registration failed' };
      }
    }
    console.log('Would register:', studentData);
    return { success: true };
  } catch (error) {
    return { success: false, error: error.message };
  }
}
function sendNotificationEmail(successCount, errorCount) {
  try {
    const email = Session.getActiveUser().getEmail();
    const subject = `Student Registration Update: ${successCount} registered, ${errorCount} errors`;
    const body = `
      Student Registration Summary
      ============================
      ✅ Successfully Registered: ${successCount}
      ❌ Errors: ${errorCount}
      Time: ${new Date().toLocaleString()}
      View the spreadsheet: ${SpreadsheetApp.getActiveSpreadsheet().getUrl()}
    `;
    MailApp.sendEmail(email, subject, body);
  } catch (error) {
    console.error('Failed to send email notification:', error);
  }
}
function notifyInvalidEntry(row, errors) {
  const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(SHEET_NAME);
  sheet.getRange(row, 1, 1, 6).setBackground('#ffcccc');
  console.error(`Row ${row} validation failed:`, errors);
}
function showStatistics() {
  const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(SHEET_NAME);
  const lastRow = sheet.getLastRow();
  if (lastRow <= 1) {
    SpreadsheetApp.getUi().alert('No data available');
    return;
  }
  const statusData = sheet.getRange(2, STATUS_COLUMN, lastRow - 1, 1).getValues();
  let registered = 0;
  let errors = 0;
  let valid = 0;
  let empty = 0;
  statusData.forEach(status => {
    const statusText = status[0].toString();
    if (statusText.includes('Registered')) registered++;
    else if (statusText.includes('Valid')) valid++;
    else if (statusText.includes('Error') || statusText.includes('❌')) errors++;
    else if (statusText.includes('Empty')) empty++;
  });
  const ui = SpreadsheetApp.getUi();
  ui.alert(
    '📊 Registration Statistics',
    `Total Rows: ${lastRow - 1}\n\n` +
    `✅ Registered: ${registered}\n` +
    `✅ Valid (not registered): ${valid}\n` +
    `❌ Errors: ${errors}\n` +
    `⚪ Empty: ${empty}`,
    ui.ButtonSet.OK
  );
}
function onEdit(e) {
  const sheet = e.source.getActiveSheet();
  if (sheet.getName() !== SHEET_NAME) {
    return;
  }
  const row = e.range.getRow();
  if (row <= 1) {
    return;
  }
  const rowData = sheet.getRange(row, 1, 1, 6).getValues()[0];
  const studentData = {
    student_name: rowData[0],
    email: rowData[1],
    dept: rowData[2],
    year: rowData[3],
    course: rowData[4],
    grade: rowData[5]
  };
  if (!studentData.student_name && !studentData.email) {
    sheet.getRange(row, STATUS_COLUMN).setValue('⚪ Empty');
    return;
  }
  const validation = validateStudentData(studentData);
  if (validation.valid) {
    sheet.getRange(row, STATUS_COLUMN).setValue('✅ Ready');
    sheet.getRange(row, 1, 1, 6).setBackground('#ffffff');
  } else {
    sheet.getRange(row, STATUS_COLUMN).setValue('❌ ' + validation.errors[0]);
    sheet.getRange(row, 1, 1, 6).setBackground('#ffcccc');
  }
}
function clearAllStatus() {
  const sheet = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(SHEET_NAME);
  const lastRow = sheet.getLastRow();
  if (lastRow > 1) {
    sheet.getRange(2, STATUS_COLUMN, lastRow - 1, 1).clearContent();
    sheet.getRange(2, 1, lastRow - 1, 6).setBackground('#ffffff');
  }
  PropertiesService.getScriptProperties().setProperty(LAST_PROCESSED_ROW_KEY, '1');
  SpreadsheetApp.getUi().alert('Status cleared!');
}
function resetTriggers() {
  const triggers = ScriptApp.getProjectTriggers();
  triggers.forEach(trigger => ScriptApp.deleteTrigger(trigger));
  SpreadsheetApp.getUi().alert('All triggers removed!');
}