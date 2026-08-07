const express = require('express');
const cors = require('cors');
const railkit = require('railkit');

const app = express();
app.use(cors());
app.use(express.json());

// The user's API Key
railkit.configure('railkit_998b297dfe53fbb25b776dd2db0b5858e464a56e7a85b2ef');

app.get('/api/checkPNRStatus/:pnr', async (req, res) => {
  try {
    const data = await railkit.checkPNRStatus(req.params.pnr);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

app.get('/api/getTrainInfo/:trainNumber', async (req, res) => {
  try {
    const data = await railkit.getTrainInfo(req.params.trainNumber);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

app.get('/api/trackTrain/:trainNumber/:date', async (req, res) => {
  try {
    const data = await railkit.trackTrain(req.params.trainNumber, req.params.date);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

app.get('/api/liveAtStation/:stnCode', async (req, res) => {
  try {
    const hrs = parseInt(req.query.hrs) || 2;
    const data = await railkit.liveAtStation(req.params.stnCode, hrs);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

app.get('/api/trainHistory/:trainNo/:journeyDate', async (req, res) => {
  try {
    const data = await railkit.trainHistory(req.params.trainNo, req.params.journeyDate);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

app.get('/api/searchTrainBetweenStations/:fromStnCode/:toStnCode', async (req, res) => {
  try {
    const data = await railkit.searchTrainBetweenStations(req.params.fromStnCode, req.params.toStnCode, req.query.date);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

app.get('/api/getAvailability/:trainNo/:fromStnCode/:toStnCode/:date/:coach/:quota', async (req, res) => {
  try {
    const p = req.params;
    const data = await railkit.getAvailability(p.trainNo, p.fromStnCode, p.toStnCode, p.date, p.coach, p.quota);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

app.get('/api/fareLookup/:trainNo/:fromStation/:toStation/:date/:class/:quota', async (req, res) => {
  try {
    const p = req.params;
    const data = await railkit.fareLookup(p.trainNo, p.fromStation, p.toStation, p.date, p.class, p.quota);
    res.json(data);
  } catch (err) {
    res.json({ success: false, error: err.message });
  }
});

const PORT = 3000;
app.listen(PORT, () => {
  console.log(`RailKit proxy server running on http://localhost:${PORT}`);
});
