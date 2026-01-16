import guru.ttslib.*;
import beads.*;
import controlP5.*;

AudioContext ac;
ControlP5 cp5;
NotificationServer notificationServer;
Printer printer;
Talker talker;
boolean talking;

RadioButton contextButtons;
RadioButton streamButtons;
CheckBox eventFilters;

Gain masterGain;
SamplePlayer backgroundPlayer;

String[] jsonFiles = {"ExampleData_1.json", "ExampleData_2.json", "ExampleData_3.json"};
String[] contexts = {"Working Out", "Walking", "Socializing", "Presenting"};
String[] contextFiles = {"workingout.wav", "walking.wav", "socializing.wav", "presentation.wav"};
String[] notificationTypes = {"Twitter", "Email", "TextMessage", "PhoneCall", "VoiceMail"};
String[] notificationFiles = {"tweet.wav", null, "text.wav", "phone.wav", "voicemail.wav"};

int currentStreamIndex = 0;
int currentContextIndex = 0;
boolean[] filters = {true, true, true, true, true};

void setup() {
  size(800, 600);
  ac = new AudioContext();
  cp5 = new ControlP5(this);
  masterGain = new Gain(ac, 1, 0.2f);
  ac.out.addInput(masterGain);
  notificationServer = new NotificationServer();
  talker = new Talker();
  printer = new Printer();
  notificationServer.addListener(talker);
  talking = true;
  setupUI();
  ac.start();
}

void draw() {
  background(50, 50, 60); 
  fill(255, 255, 255);
  textSize(30);
  text("Nomadic Radio Simulator", 230, 40);
  textSize(18);
  fill(200, 200, 200); 
  text("Please select a context and notification type before choosing a stream.", 120, 80);
}

void setupUI() {
  contextButtons = cp5.addRadioButton("contextSelector")
    .setPosition(50, 120)
    .setSize(20, 20)
    .setSpacingColumn(150)
    .setSpacingRow(40)
    .addItem("Working Out", 0)
    .addItem("Walking", 1)
    .addItem("Socializing", 2)
    .addItem("Presenting", 3)
    .setColorLabel(color(0, 0, 0)) 
    .setColorActive(color(0, 255, 0))
    .setColorForeground(color(100, 100, 100))
    .setColorBackground(color(200, 200, 200));

  streamButtons = cp5.addRadioButton("streamSelector")
    .setPosition(450, 120)
    .setSize(20, 20)
    .setSpacingColumn(150)
    .setSpacingRow(40)
    .addItem("Stream 1", 0)
    .addItem("Stream 2", 1)
    .addItem("Stream 3", 2)
    .setColorLabel(color(0, 0, 0)) 
    .setColorActive(color(0, 255, 0))
    .setColorForeground(color(100, 100, 100))
    .setColorBackground(color(200, 200, 200));

  eventFilters = cp5.addCheckBox("eventFilters")
    .setPosition(250, 120)
    .setSize(20, 20)
    .setSpacingColumn(150)
    .setSpacingRow(40)
    .addItem("Twitter", 0)
    .addItem("Email", 1)
    .addItem("TextMessage", 2)
    .addItem("PhoneCall", 3)
    .addItem("VoiceMail", 4)
    .setColorLabel(color(0, 0, 0)) 
    .setColorActive(color(0, 255, 0))
    .setColorForeground(color(100, 100, 100))
    .setColorBackground(color(200, 200, 200));

  contextButtons.deactivateAll();
  streamButtons.deactivateAll();
  eventFilters.deactivateAll();
}

void controlEvent(ControlEvent theEvent) {
  if (theEvent.isFrom(contextButtons)) {
    int contextIndex = (int) theEvent.getValue();
    if (contextIndex != -1) {
      switchContext(contextIndex);
      currentContextIndex = contextIndex;
    } else {
      stopBackgroundAudio();
    }
  } else if (theEvent.isFrom(streamButtons)) {
    int streamIndex = (int) theEvent.getValue();
    if (streamIndex != -1) {
      switchStream(streamIndex);
      currentStreamIndex = streamIndex;
    } else {
      notificationServer.purgeTasksAndCancel();
    }
  } else if (theEvent.isFrom(eventFilters)) {
    for (int i = 0; i < eventFilters.getItems().size(); i++) {
      filters[i] = eventFilters.getState(i);
    }
  }
}

void stopBackgroundAudio() {
  if (backgroundPlayer != null) {
    backgroundPlayer.kill();
    masterGain.clearInputConnections();
    backgroundPlayer = null;
  }
}

void playNotification(Notification notification) {
    NotificationType type = notification.getType();
    int priority = notification.getPriorityLevel();
    
    if (currentContextIndex == 3 && priority < 3) {
        println("Silenced " + type);
        return; 
    }

    switch (type) {
        case Tweet:
            playSound("tweet.wav", priority);
            break;
        case Email:
            playProgrammaticAudio(priority);
            break;
        case TextMessage:
            playSound("text.wav", priority);
            break;
        case PhoneCall:
            playSound("phone.wav", priority);
            break;
        case VoiceMail:
            playSound("voicemail.wav", priority);
            break;
        default:
            println("Unknown notification type: " + type);
    }
}

void editNotification(SamplePlayer player, Gain notificationGain, int contextIndex, int priority) {
  BiquadFilter notificationFilter;
  switch (contextIndex) {
    case 0:
      notificationGain.setGain(0.3f + 0.3f * priority);
      break;
    case 1:
      notificationFilter = new BiquadFilter(ac, BiquadFilter.Type.LP, 1500.0f, 1.0f);
      notificationFilter.addInput(player);
      notificationGain.addInput(notificationFilter);
      notificationGain.setGain(0.1f + 0.1f * priority);
      break;
    case 2:
      notificationFilter = new BiquadFilter(ac, BiquadFilter.Type.BP_PEAK, 1200.0f, 1.0f);
      notificationFilter.addInput(player);
      notificationGain.addInput(notificationFilter);
      notificationGain.setGain(0.05f + 0.05f * priority);
      break;
    case 3:
      notificationFilter = new BiquadFilter(ac, BiquadFilter.Type.LP, 800.0f, 0.8f);
      notificationFilter.addInput(player);
      notificationGain.addInput(notificationFilter);
      notificationGain.setGain(0.02f + 0.02f * priority);
      break;
    default:
      notificationGain.setGain(0.6f + 0.1f * priority);
  }
}

void playSound(String fileName, int priority) {
    if (fileName == null) return;
    try {
        SamplePlayer player = new SamplePlayer(ac, new Sample(dataPath(fileName)));
        Glide pitchGlide = new Glide(ac, 1.0f + 0.1f * priority, 50);
        player.setPitch(pitchGlide);
        
        Envelope gainEnvelope = new Envelope(ac, 0.0f);
        gainEnvelope.addSegment(0.5f, 100);
        gainEnvelope.addSegment(0.5f + 0.1f * priority, 300);
        gainEnvelope.addSegment(0.0f, 500);
        
        Gain notificationGain = new Gain(ac, 1, gainEnvelope);
        editNotification(player, notificationGain, currentContextIndex, priority);
        notificationGain.addInput(player);

        if (priority == 4) { 
            Reverb reverb = new Reverb(ac);
            reverb.setSize(0.7f);
            reverb.setDamping(0.2f);
            reverb.addInput(notificationGain);
            masterGain.addInput(reverb);
        } else {
            masterGain.addInput(notificationGain);
        }

        player.start();
    } catch (Exception e) {
        println("Error playing sound: " + fileName + " - " + e.getMessage());
    }
}

void playProgrammaticAudio(int priority) {
  WavePlayer sineWave = new WavePlayer(ac, 440.0f + priority * 50, Buffer.SINE);
  Envelope envelope = new Envelope(ac, 0.0f);
  envelope.addSegment(0.5f, 100);
  envelope.addSegment(0.3f, 300);
  envelope.addSegment(0.0f, 500);
  Gain gain = new Gain(ac, 1, envelope);
  gain.addInput(sineWave);
  Reverb reverb = new Reverb(ac);
  if (priority >= 3) {
    reverb.setSize(0.6f);
    reverb.setDamping(0.2f);
  }
  reverb.addInput(gain);
  masterGain.addInput(reverb);
  ac.out.addDependent(envelope);
}

void switchContext(int contextIndex) {
  try {
    if (backgroundPlayer != null) {
      backgroundPlayer.kill();
      masterGain.clearInputConnections();
    }
    backgroundPlayer = new SamplePlayer(ac, new Sample(dataPath(contextFiles[contextIndex])));
    backgroundPlayer.setLoopType(SamplePlayer.LoopType.LOOP_FORWARDS);
    backgroundPlayer.setKillOnEnd(false);
    Gain bgGain = new Gain(ac, 1, 0.2f);
    bgGain.addInput(backgroundPlayer);
    masterGain.addInput(bgGain);
    backgroundPlayer.start();
    currentContextIndex = contextIndex;
  } catch (Exception e) {
    println("Error loading background sound for context: " + e.getMessage());
  }
}

void switchStream(int streamIndex) {
  currentStreamIndex = streamIndex;
  notificationServer.purgeTasksAndCancel();
  try {
    JSONArray jsonData = loadJSONArray(dataPath(jsonFiles[streamIndex]));
    JSONArray filteredData = new JSONArray();
    for (int i = 0; i < jsonData.size(); i++) {
      JSONObject notification = jsonData.getJSONObject(i);
      String type = notification.getString("type");
      if (processNotification(type)) {
        filteredData.append(notification);
      }
    }
    notificationServer.loadAndScheduleJSONData(filteredData);
  } catch (Exception e) {
    println("Error loading JSON data: " + e.getMessage());
  }
}

boolean processNotification(String type) {
  switch (type) {
    case "Tweet": return filters[0];
    case "Email": return filters[1];
    case "TextMessage": return filters[2];
    case "PhoneCall": return filters[3];
    case "VoiceMail": return filters[4];
    default: return false;
  }
}

class Printer implements NotificationListener {
  public void notificationReceived(Notification notification) {
    playNotification(notification);
    println(notification.getType() + " notification received at " + notification.getTimestamp() + " ms");
  }
}

class Talker implements NotificationListener {
  SpeechWrapper wrapper;

  public Talker() {
    this.wrapper = new SpeechWrapper();
  }

  private void editTTS() {
    switch (currentContextIndex) {
      case 0: wrapper.setVolume(1.0f); break;
      case 1: wrapper.setVolume(0.8f); break;
      case 2: wrapper.setVolume(0.6f); break;
      case 3: wrapper.setVolume(0.2f); break;
      default: wrapper.setVolume(1.0f);
    }
  }

  public void notificationReceived(Notification notification) {
    playNotification(notification);
    
    String outputSpeech;
    if (currentContextIndex == 1) { 
      outputSpeech = "New " + notification.getType() + " from " + notification.getSender();
    } else {
      outputSpeech = "New " + notification.getType() + " from " + notification.getSender();
      if (!notification.getMessage().isEmpty()) {
        outputSpeech += ": " + notification.getMessage();
      }
    }
    
    editTTS();
    wrapper.textToSpeechAudio(outputSpeech);
  }
}
