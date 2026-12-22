// Comparaison des offres de démonstration, sans achat.
const { listDemoOffers } = require('../services/subscriptionPrototype.service');

function compareDemoPeriods(monthlyId, yearlyId) {
  const { offers } = listDemoOffers();
  const monthly = offers.find(offer => offer.id === monthlyId);
  const yearly = offers.find(offer => offer.id === yearlyId);
  if (monthlyId !== 'premium-monthly-demo' || yearlyId !== 'premium-yearly-demo' || !monthly || !yearly || monthly.interval !== 'month' || yearly.interval !== 'year' ||
      monthly.currency !== yearly.currency || monthly.availability || yearly.availability ||
      !monthly.demoOnly || !yearly.demoOnly) throw new Error('Offres de démonstration incompatibles');
  const annualized = monthly.amountXof * 12;
  if (!Number.isSafeInteger(annualized)) throw new Error('Montant hors limites');
  return {
    demoOnly: true,
    currency: monthly.currency,
    monthlyAmount: monthly.amountXof,
    annualizedMonthlyAmount: annualized,
    yearlyAmount: yearly.amountXof,
    yearlySavings: annualized - yearly.amountXof,
  };
}

module.exports = { compareDemoPeriods };