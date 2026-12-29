// PendTech Radar
// Arduino format: angle,distance.
// D = demo mode, M = mute buzzer, button = tracking on/off
// S = save session report, R = start/stop video recording
// P = play/stop replay, V = voice alerts on/off

import processing.serial.*;
import javax.sound.sampled.*;
import java.io.OutputStreamWriter;
import java.io.OutputStream;

final String PORT = "COM5";      // change to your Arduino port
final int MAX_CM    = 40;        // radar range
final int DANGER_CM = 15;        // red zone and buzzer
final int FADE_MS   = 3000;

final color BG    = color(4, 10, 24);
final color CYAN  = color(0, 229, 255);
final color GREEN = color(50, 255, 120);
final color YELL  = color(255, 220, 0);
final color RED   = color(255, 20, 40);
final color TXT   = color(225, 245, 255);

Serial myPort;
Clip buzzer;
boolean demo = false, muted = false, trackOn = false;
volatile int iAngle = 90, iDistance = 0, level = 0, levelTime = 0;

float sweep = 90;
float[] trail = new float[30];
float[] echoDist = new float[181];
int[] echoTime = new int[181];
float cx, cy, R;

float[] history = new float[90];
String[] events = { "Waiting for targets", "", "", "" };
int lastHit = -2000;
int demoA = 0, demoStep = 1;

// session report
int detections = 0, closest = 9999, lastSeen = -10000;
String closestTime = "--", sessionStart;
ArrayList<String> report = new ArrayList<String>();
boolean saveRequested = false;

// record and replay
final String REC_FILE = "recording.dat";   // readings, used by Replay
String FFMPEG = "ffmpeg";                 // found automatically in setup()
String videoName = "", lastVideo = "";    // lastVideo goes into the report
final String FFMPEG_ZIP = "https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip";
volatile boolean gettingFfmpeg = false;
Process videoProc;
OutputStream videoOut;
int videoW, videoH;
boolean recording = false, replaying = false;
int recStart, replayStart, replayIndex;
ArrayList<String> rec = new ArrayList<String>();
String[] replayData;

// voice
boolean voiceOn = true, locked = false;
int lastSpoken = -10000;
PrintWriter voice;

String note = "";
int noteTime = -10000;

void setup() {
  size(1300, 780);
  surface.setResizable(true);
  surface.setTitle("PendTech Radar");
  smooth(8);
  textFont(createFont("Bahnschrift", 64));
  for (int i = 0; i < trail.length; i++) trail[i] = 90;
  makeBuzzer();
  findFfmpeg();
  makeVoice();
  resetSession();
  try {
    myPort = new Serial(this, PORT, 9600);
    myPort.bufferUntil('.');
  }
  catch (Exception e) {
    println("Could not open " + PORT + ". Available ports:");
    printArray(Serial.list());
    demo = true;
  }
}

void draw() {
  background(BG);
  cx = width / 2.0;
  cy = height - 90;
  R  = max(100, min(width / 2.0 - 60, height - 200));

  if (replaying) runReplay();
  else if (demo) runDemo();
  if (millis() - levelTime > 800) level = 0;
  sweep = lerp(sweep, iAngle, 0.5);
  for (int i = trail.length - 1; i > 0; i--) trail[i] = trail[i - 1];
  trail[0] = sweep;

  drawBackdrop();
  drawGrid();
  drawSweep();
  drawEchoes();
  drawHUD();
  drawGraph();
  drawLog();
  drawAlarm();
  drawButton();
  drawOptions();
  drawBoot();

  if (saveRequested) {   // done here so the screenshot has the full frame
    saveRequested = false;
    saveReport();
  }
  if (recording && frameCount % 2 == 0) writeFrame();
}

// ---------- data ----------
void serialEvent(Serial p) {
  String s = p.readStringUntil('.');
  if (s == null || demo || replaying) return;
  s = trim(s.substring(0, s.length() - 1));
  if (s.startsWith("L")) {          // lock message from Arduino
    setLock(int(s.substring(1)));
    return;
  }
  String[] v = split(s, ',');
  if (v.length != 2) return;
  addReading(int(v[0]), int(v[1]));
}

synchronized void addReading(int a, int d) {
  a = constrain(a, 0, 180);
  if (recording) rec.add((millis() - recStart) + ",R," + a + "," + d);
  iAngle = a;
  iDistance = d;
  boolean hit = d > 0 && d < MAX_CM;
  int lv = !hit ? 0 : (d < DANGER_CM ? 2 : 1);
  // hold the alert briefly so colours don't flicker
  if (lv >= level || millis() - levelTime > 500) {
    level = lv;
    levelTime = millis();
  }
  echoDist[a] = hit ? d : 0;
  if (hit) echoTime[a] = millis();
  if (d > 2 && d < MAX_CM) countHit(a, d);   // ignore 0-2 cm sensor noise
}

// count detections and remember the closest one
void countHit(int a, int d) {
  boolean isNew = millis() - lastSeen > 800;
  if (isNew && millis() - lastSeen > 2000) speak("Object detected", false);
  lastSeen = millis();
  if (replaying) return;            // replay is not counted again
  if (isNew) {
    detections++;
    report.add(clock() + "," + a + "," + d);
  }
  if (d < closest) {
    closest = d;
    closestTime = clock();
  }
}

synchronized void setLock(int a) {
  if (recording) rec.add((millis() - recStart) + ",L," + a);
  if (a >= 0 && !locked) speak("Target locked", true);
  locked = a >= 0;
}

void runDemo() {
  if (frameCount % 2 != 0) return;
  demoA = constrain(demoA + demoStep, 0, 180);
  if (demoA == 180 || demoA == 0) demoStep *= -1;
  int d = 100;
  if (demoA > 40 && demoA < 55)   d = 28;
  if (demoA > 110 && demoA < 125) d = 11;
  addReading(demoA, d);
}

// ---------- controls ----------
void keyPressed() {
  if (key == 'm' || key == 'M') muted = !muted;
  if (key == 'd' || key == 'D') {
    if (replaying) stopReplay();
    demo = !demo;
    clearRadar();
    resetSession();                 // never mix demo and live numbers
  }
  if (key == 's' || key == 'S') saveRequested = true;
  if (key == 'r' || key == 'R') toggleRecording();
  if (key == 'p' || key == 'P') toggleReplay();
  if (key == 'v' || key == 'V') toggleVoice();
}

void toggleReplay() {
  if (replaying) stopReplay();
  else startReplay();
}

void toggleVoice() {
  voiceOn = !voiceOn;
  showNote(voiceOn ? "Voice on" : "Voice off");
  if (voiceOn) speak("Voice alerts on", true);
}

void clearRadar() {
  echoDist = new float[181];
  iDistance = 0;
  level = 0;
  locked = false;
  lastSeen = -10000;
}

void mousePressed() {
  if (mouseX > 24 && mouseX < 254 && mouseY > height - 56 && mouseY < height - 16) {
    trackOn = !trackOn;
    if (myPort != null) myPort.write(trackOn ? 'T' : 'N');
  }
  int b = optionAt(mouseX, mouseY);
  if (b == 0) saveRequested = true;
  if (b == 1) toggleRecording();
  if (b == 2) toggleReplay();
  if (b == 3) toggleVoice();
}

void drawButton() {
  color c = trackOn ? RED : CYAN;
  stroke(c);
  strokeWeight(2);
  fill(c, trackOn ? 120 : 40);
  rect(24, height - 56, 230, 40, 20);
  fill(TXT);
  textSize(18);
  textAlign(CENTER, CENTER);
  text(trackOn ? "Tracking: ON" : "Tracking: OFF", 139, height - 38);
}

// ---------- option buttons (bottom right) ----------
float optionW() { return min(105, (width / 2.0 - 238) / 4); }
float optionX(int i) { return width - 24 - (4 - i) * optionW() - (3 - i) * 8; }

int optionAt(float x, float y) {
  if (y < height - 56 || y > height - 16) return -1;
  for (int i = 0; i < 4; i++) {
    if (x > optionX(i) && x < optionX(i) + optionW()) return i;
  }
  return -1;
}

void drawOptions() {
  String[] labels = { "Report", recording ? "Stop Rec" : "Record",
                      replaying ? "Stop" : "Replay", voiceOn ? "Voice: ON" : "Voice: OFF" };
  boolean[] active = { false, recording, replaying, voiceOn };
  for (int i = 0; i < 4; i++) {
    color c = (i == 1 && recording) ? RED : CYAN;
    stroke(c);
    strokeWeight(2);
    fill(c, active[i] ? 120 : 40);
    rect(optionX(i), height - 56, optionW(), 40, 20);
    fill(TXT);
    textSize(15);
    textAlign(CENTER, CENTER);
    text(labels[i], optionX(i) + optionW() / 2, height - 38);
  }
}

// ---------- session report ----------
String clock() { return nf(hour(), 2) + ":" + nf(minute(), 2) + ":" + nf(second(), 2); }
String stamp() { return year() + nf(month(), 2) + nf(day(), 2) + "_" + nf(hour(), 2) + nf(minute(), 2) + nf(second(), 2); }
String today() { return year() + "-" + nf(month(), 2) + "-" + nf(day(), 2); }

synchronized void resetSession() {
  detections = 0;
  closest = 9999;
  closestTime = "--";
  report.clear();
  sessionStart = today() + " " + clock();
}

synchronized void saveReport() {
  String name = "reports/radar_" + stamp();
  ArrayList<String> out = new ArrayList<String>();
  out.add("PendTech Radar session report");
  out.add("Source," + (demo ? "Demo (simulated)" : "Live sensor"));
  out.add("Session start," + sessionStart);
  out.add("Report saved," + today() + " " + clock());
  out.add("Total detections," + detections);
  out.add("Closest distance (cm)," + (closest == 9999 ? "--" : str(closest)));
  out.add("Closest seen at," + closestTime);
  out.add("");
  out.add("Time,Angle (deg),First distance (cm)");
  out.addAll(report);
  saveStrings(sketchPath(name + ".csv"), out.toArray(new String[0]));
  save(sketchPath(name + ".png"));
  if (recording) toggleRecording();   // finish the video so it can be linked
  saveHtml(name);
  showNote("Report saved in reports folder");
}

// one page with the numbers, screenshot and video; opens in any browser
void saveHtml(String name) {
  String shot = name.substring(name.lastIndexOf('/') + 1) + ".png";
  ArrayList<String> h = new ArrayList<String>();
  h.add("<!DOCTYPE html><html><head><meta charset='utf-8'><title>PendTech Radar Report</title></head>");
  h.add("<body style='font-family:sans-serif;max-width:900px;margin:auto;padding:20px'>");
  h.add("<h1>PendTech Radar session report</h1>");
  h.add("<p>Source: " + (demo ? "Demo (simulated)" : "Live sensor") + "<br>Session start: " + sessionStart);
  h.add("<br>Total detections: " + detections);
  h.add("<br>Closest distance: " + (closest == 9999 ? "--" : closest + " cm") + " at " + closestTime + "</p>");
  h.add("<h2>Video</h2>");
  if (lastVideo.length() > 0) {
    h.add("<video src='../videos/" + lastVideo + "' controls style='width:100%'></video>");
    h.add("<p><a href='../videos/" + lastVideo + "'>" + lastVideo + "</a></p>");
  } else {
    h.add("<p>No video was recorded in this run.</p>");
  }
  h.add("<h2>Screenshot</h2><img src='" + shot + "' style='width:100%'>");
  h.add("<h2>Detections</h2><table border='1' cellpadding='6'><tr><th>Time</th><th>Angle (deg)</th><th>Distance (cm)</th></tr>");
  for (String row : report) h.add("<tr><td>" + row.replace(",", "</td><td>") + "</td></tr>");
  h.add("</table></body></html>");
  saveStrings(sketchPath(name + ".html"), h.toArray(new String[0]));
}

// ---------- record / replay ----------
synchronized void toggleRecording() {
  if (replaying) {
    showNote("Stop replay (P) before recording");
    return;
  }
  if (!recording) {
    if (gettingFfmpeg) {
      showNote("Please wait, video converter is downloading");
      return;
    }
    rec.clear();
    recStart = millis();
    recording = true;
    startVideo();
    return;
  }
  recording = false;
  stopVideo();
  boolean saved = videoName.equals(lastVideo) && lastVideo.length() > 0;
  if (!rec.isEmpty()) saveStrings(sketchPath(REC_FILE), rec.toArray(new String[0]));
  showNote(saved ? "Saved videos/" + lastVideo : "Video failed. See videos/ffmpeg_log.txt");
}

// ---------- video ----------
void findFfmpeg() {
  String[] places = { System.getenv("LOCALAPPDATA") + "/Microsoft/WinGet/Links/ffmpeg.exe",
                      "C:/ffmpeg/bin/ffmpeg.exe",
                      sketchPath("ffmpeg.exe") };
  for (String f : places) {
    if (new File(f).exists()) FFMPEG = f;
  }
  if (!FFMPEG.equals("ffmpeg")) return;
  try {                      // is it already installed?
    new ProcessBuilder("ffmpeg", "-version").start().destroy();
  }
  catch (Exception e) {      // no: fetch it once into the sketch folder
    if (System.getProperty("os.name").toLowerCase().contains("win")) {
      gettingFfmpeg = true;
      thread("downloadFfmpeg");
    }
  }
}

void downloadFfmpeg() {      // about 110 MB, first run only
  File part = new File(sketchPath("ffmpeg.part"));
  File exe = new File(sketchPath("ffmpeg.exe"));
  try (java.util.zip.ZipInputStream zip =
         new java.util.zip.ZipInputStream(new java.net.URL(FFMPEG_ZIP).openStream())) {
    java.util.zip.ZipEntry entry;
    while ((entry = zip.getNextEntry()) != null) {
      if (entry.getName().endsWith("bin/ffmpeg.exe")) {
        java.nio.file.Files.copy(zip, part.toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
        if (part.renameTo(exe)) FFMPEG = exe.getAbsolutePath();
        break;
      }
    }
  }
  catch (Exception e) {
    println("Video converter download failed: " + e);
  }
  gettingFfmpeg = false;
  showNote(exe.exists() ? "Video recording is ready" : "Download failed. Check internet and restart");
}

void startVideo() {
  try {
    File folder = new File(sketchPath("videos"));
    folder.mkdirs();
    videoW = pixelWidth;
    videoH = pixelHeight;
    videoName = "radar_" + stamp() + ".mp4";
    ProcessBuilder pb = new ProcessBuilder(FFMPEG, "-y",
      "-f", "rawvideo", "-pix_fmt", "argb", "-s", videoW + "x" + videoH,
      "-use_wallclock_as_timestamps", "1", "-i", "-",
      "-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2", "-r", "30",
      "-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p",
      new File(folder, videoName).getAbsolutePath());
    pb.redirectErrorStream(true);
    pb.redirectOutput(new File(folder, "ffmpeg_log.txt"));
    videoProc = pb.start();
    videoOut = videoProc.getOutputStream();
  }
  catch (Exception e) {
    println("Video not available: " + e);
    videoOut = null;
    showNote("ffmpeg not found, no video");
  }
}

void writeFrame() {
  if (videoOut == null) return;
  if (pixelWidth != videoW || pixelHeight != videoH) {   // window resized
    toggleRecording();
    return;
  }
  loadPixels();
  byte[] data = new byte[pixels.length * 4];
  java.nio.ByteBuffer.wrap(data).asIntBuffer().put(pixels);
  try {
    videoOut.write(data);
  }
  catch (Exception e) {
    println("Video stopped, see videos/ffmpeg_log.txt: " + e);
    videoOut = null;
  }
}

void stopVideo() {
  if (videoOut == null) return;
  try {
    videoOut.close();
    if (videoProc.waitFor() == 0) lastVideo = videoName;   // file finished
  }
  catch (Exception e) {
    println("Could not finish video: " + e);
  }
  videoOut = null;
}

void exit() {                // closing the window while recording
  stopVideo();
  super.exit();
}

void startReplay() {
  if (recording) toggleRecording();
  File f = new File(sketchPath(REC_FILE));
  replayData = f.exists() ? loadStrings(f) : null;
  if (replayData == null || replayData.length == 0) {
    showNote("No recording yet. Press R to make one");
    return;
  }
  replaying = true;
  restartReplay();
}

void restartReplay() {
  clearRadar();
  replayIndex = 0;
  replayStart = millis();
}

void stopReplay() {
  replaying = false;
  clearRadar();
}

void runReplay() {
  int now = millis() - replayStart;
  while (replayIndex < replayData.length) {
    String[] v = split(replayData[replayIndex], ',');
    if (v.length >= 3) {
      if (int(v[0]) > now) return;
      if (v[1].equals("L")) setLock(int(v[2]));
      else if (v.length == 4) addReading(int(v[2]), int(v[3]));
    }
    replayIndex++;
  }
  restartReplay();                  // loop until P is pressed
}

// ---------- voice ----------
// uses the speech engine already in the laptop, no library needed
void makeVoice() {
  String os = System.getProperty("os.name").toLowerCase();
  if (!os.contains("win")) return;  // Mac/Linux handled in speak()
  try {
    ProcessBuilder pb = new ProcessBuilder("powershell", "-NoProfile", "-Command",
      "$w = New-Object -ComObject WScript.Shell; "
      + "1..50 | ForEach-Object { $w.SendKeys([char]175) }; "   // laptop volume to max
      + "Add-Type -AssemblyName System.Speech; "
      + "$s = New-Object System.Speech.Synthesis.SpeechSynthesizer; "
      + "$s.Volume = 100; "
      + "while (($l = [Console]::In.ReadLine()) -ne $null) { $s.Speak($l) }");
    pb.redirectErrorStream(true);
    voice = new PrintWriter(new OutputStreamWriter(pb.start().getOutputStream()), true);
  }
  catch (Exception e) {
    println("Voice not available: " + e);
  }
}

void speak(String words, boolean urgent) {
  if (!voiceOn || millis() < 3000) return;
  if (!urgent && millis() - lastSpoken < 2500) return;
  lastSpoken = millis();
  if (voice != null) {
    voice.println(words);
    return;
  }
  String os = System.getProperty("os.name").toLowerCase();
  if (os.contains("win")) return;
  try {
    new ProcessBuilder(os.contains("mac") ? "say" : "espeak", words).start();
  }
  catch (Exception e) {
    println("Voice not available: " + e);
  }
}

void showNote(String s) {
  note = s;
  noteTime = millis();
}

// the small line under the title
String statusText() {
  if (millis() - noteTime < 3000) return note;
  String s = replaying ? "Replay mode" : (demo ? "Demo mode" : "Listening on " + PORT);
  if (gettingFfmpeg) s += "  (downloading video converter...)";
  if (recording) s += "  (REC)";
  if (muted) s += "  (muted)";
  return s;
}

// ---------- buzzer ----------
void makeBuzzer() {
  try {
    byte[] b = new byte[11025];              // 0.25 s loop
    for (int i = 0; i < 6600; i++) {         // beep, then a short gap
      b[i] = (byte)((i / 12) % 2 == 0 ? 25 : -25);
    }
    buzzer = AudioSystem.getClip();
    buzzer.open(new AudioFormat(44100, 8, 1, true, false), b, 0, b.length);
  }
  catch (Exception e) {
    println("Sound not available: " + e);
    buzzer = null;
  }
}

void drawAlarm() {
  boolean danger = level == 2 && millis() > 3000;
  if (buzzer != null) {
    if (danger && !muted) {
      if (!buzzer.isRunning()) buzzer.loop(Clip.LOOP_CONTINUOUSLY);
    } else if (buzzer.isRunning()) {
      buzzer.stop();
    }
  }
  if (!danger || (millis() / 125) % 2 != 0) return;

  noFill();
  stroke(RED);
  strokeWeight(24);
  rect(0, 0, width, height);
  noStroke();
  fill(RED);
  rect(cx - 210, cy - R * 0.55 - 35, 420, 70, 12);
  fill(255);
  textAlign(CENTER, CENTER);
  textSize(40);
  text("!! DANGER !!", cx, cy - R * 0.55 - 4);
}

// ---------- radar ----------
color levelColor() { return level == 2 ? RED : (level == 1 ? YELL : GREEN); }
float px(float a, float r) { return cx + r * cos(radians(a)); }
float py(float a, float r) { return cy - r * sin(radians(a)); }

void drawBackdrop() {
  stroke(CYAN, 12);
  strokeWeight(1);
  for (int x = 0; x < width; x += 40) line(x, 0, x, height);
  for (int y = 0; y < height; y += 40) line(0, y, width, y);
}

void drawGrid() {
  noFill();
  for (int i = 1; i <= 4; i++) {
    float d = 2 * R * i / 4;
    stroke(CYAN, 140);
    strokeWeight(1.5);
    arc(cx, cy, d, d, PI, TWO_PI);
  }
  stroke(CYAN, 60);
  line(cx - R, cy, cx + R, cy);
  for (int a = 0; a <= 180; a += 30) line(cx, cy, px(a, R), py(a, R));

  fill(TXT, 180);
  textSize(15);
  textAlign(CENTER, CENTER);
  for (int a = 0; a <= 180; a += 30) text(a + "°", px(a, R + 24), py(a, R + 24));
  for (int i = 1; i <= 4; i++) text(i * MAX_CM / 4 + " cm", cx + R * i / 4 - 22, cy + 16);
}

void drawSweep() {
  color c = levelColor();
  noStroke();
  for (int i = 0; i < trail.length - 1; i++) {
    fill(c, 80 * (1 - i / float(trail.length)));
    triangle(cx, cy, px(trail[i], R), py(trail[i], R), px(trail[i + 1], R), py(trail[i + 1], R));
  }
  stroke(c);
  strokeWeight(5);
  line(cx, cy, px(sweep, R), py(sweep, R));
  noStroke();
  fill(c);
  circle(cx, cy, 16);
}

void drawEchoes() {
  for (int a = 0; a <= 180; a++) {
    int age = millis() - echoTime[a];
    if (echoDist[a] <= 0 || age > FADE_MS) continue;
    float r = R * echoDist[a] / MAX_CM;
    color c = echoDist[a] < DANGER_CM ? RED : YELL;
    float alpha = 255 * (1 - age / float(FADE_MS));
    stroke(c, alpha * 0.5);
    strokeWeight(5);
    line(px(a, r), py(a, r), px(a, R), py(a, R));
    noStroke();
    fill(c, alpha);
    circle(px(a, r), py(a, r), 12);
  }
}

// ---------- HUD ----------
void drawHUD() {
  color c = levelColor();
  textAlign(CENTER, CENTER);
  fill(TXT);
  textSize(36);
  text("PendTech Radar", cx, 34);
  textSize(14);
  fill(demo || replaying ? YELL : GREEN);
  text(statusText(), cx, 64);

  boolean hit = iDistance > 0 && iDistance < MAX_CM;
  card(24, "Angle", iAngle + "°", CYAN);
  card(width - 254, "Distance", hit ? iDistance + " cm" : "--", c);

  String msg = level == 0 ? "Area clear" : (level == 2 ? "DANGER: object very close" : "Caution: object detected");
  stroke(c);
  strokeWeight(2);
  fill(c, 60);
  rect(cx - 180, height - 56, 360, 40, 20);
  textAlign(CENTER, CENTER);
  fill(TXT);
  textSize(20);
  text(msg, cx, height - 38);
}

void card(float x, String label, String value, color c) {
  stroke(c);
  strokeWeight(2);
  fill(10, 25, 50);
  rect(x, 24, 230, 110, 16);
  textAlign(LEFT, BASELINE);
  fill(TXT, 170);
  textSize(16);
  text(label, x + 18, 52);
  fill(c);
  textSize(52);
  text(value, x + 18, 112);
}

void panel(float x, String title) {
  stroke(CYAN, 90);
  strokeWeight(1);
  fill(10, 25, 50);
  rect(x, 146, 190, 90, 10);
  fill(CYAN);
  textSize(13);
  textAlign(LEFT, BASELINE);
  text(title, x + 10, 164);
}

void drawGraph() {
  if (frameCount % 3 == 0) {
    for (int i = 0; i < history.length - 1; i++) history[i] = history[i + 1];
    boolean hit = iDistance > 0 && iDistance < MAX_CM;
    history[history.length - 1] = hit ? 1 - iDistance / float(MAX_CM) : 0;
  }
  panel(24, "Proximity signal");
  stroke(levelColor());
  strokeWeight(1.5);
  noFill();
  beginShape();
  for (int i = 0; i < history.length; i++) vertex(34 + i * 1.9, 226 - history[i] * 50);
  endShape();
}

void drawLog() {
  if (level > 0 && iDistance > 0 && iDistance < MAX_CM) {
    if (millis() - lastHit > 800) {
      for (int i = events.length - 1; i > 0; i--) events[i] = events[i - 1];
      events[0] = nf(hour(), 2) + ":" + nf(minute(), 2) + ":" + nf(second(), 2)
        + "  " + iDistance + " cm  " + iAngle + "°";
    }
    lastHit = millis();
  }
  float x = width - 214;
  panel(x, "Detection log");
  for (int i = 0; i < events.length; i++) {
    fill(TXT, 230 - i * 50);
    text(events[i], x + 10, 181 + i * 16);
  }
}

void drawBoot() {
  if (millis() > 2500) return;
  background(BG);
  textAlign(CENTER, CENTER);
  textSize(28);
  fill(GREEN);
  text("Starting PendTech Radar...", cx, height / 2 - 30);
  noStroke();
  rect(cx - 200, height / 2 + 20, 400 * millis() / 2500.0, 10, 5);
}
