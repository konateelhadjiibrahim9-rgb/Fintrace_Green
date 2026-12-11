const aiService = require('./ai.service');

describe('WO-09 ESG prompt contract', () => {
  test('bases ESG analysis on transactions without claiming to use a profile', () => {
    const prompt = aiService.buildESGAnalysisPrompt([
      { type: 'expense', amount: 900, category: 'Transport' },
    ]);

    expect(prompt).toContain('"category": "Transport"');
    expect(prompt).toContain('uniquement');
    expect(prompt).not.toContain('Profil utilisateur');
  });
});
