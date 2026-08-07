const fs = require('fs');
const railkit = require('railkit');

railkit.configure('railkit_998b297dfe53fbb25b776dd2db0b5858e464a56e7a85b2ef');

async function generateResponses() {
  const responses = {};

  try {
    responses['checkPNRStatus'] = await railkit.checkPNRStatus('1234567890').catch(e => ({ error: e.message }));
  } catch(e) {}

  try {
    responses['getTrainInfo'] = await railkit.getTrainInfo('12345').catch(e => ({ error: e.message }));
  } catch(e) {}

  try {
    responses['trackTrain'] = await railkit.trackTrain('12345', 'today').catch(e => ({ error: e.message }));
  } catch(e) {}

  try {
    responses['liveAtStation'] = await railkit.liveAtStation('NDLS', 2).catch(e => ({ error: e.message }));
  } catch(e) {}

  try {
    responses['trainHistory'] = await railkit.trainHistory('12345', '15-04-2025').catch(e => ({ error: e.message }));
  } catch(e) {}

  try {
    responses['searchTrainBetweenStations'] = await railkit.searchTrainBetweenStations('NDLS', 'BCT', '').catch(e => ({ error: e.message }));
  } catch(e) {}

  try {
    responses['getAvailability'] = await railkit.getAvailability('12496', 'ASN', 'DDU', '27-12-2025', '2A', 'GN').catch(e => ({ error: e.message }));
  } catch(e) {}

  try {
    responses['fareLookup'] = await railkit.fareLookup('12313', '06-06-2026', 'ASN', 'NDLS', '3A', 'GN').catch(e => ({ error: e.message }));
  } catch(e) {}

  fs.writeFileSync('api_responses.json', JSON.stringify(responses, null, 2));
  console.log('Saved to api_responses.json');
}

generateResponses();
