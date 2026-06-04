import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fin_trace/data/models/partner_model.dart';
import 'package:fin_trace/core/utils/app_logger.dart';

class PartnerRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<PartnerModel>> getAllPartners({bool activeOnly = true}) async {
    try {
      Query query = _firestore.collection('partners');

      if (activeOnly) {
        query = query.where('isActive', isEqualTo: true);
      }

      final querySnapshot = await query.get();

      final partners = querySnapshot.docs
          .map((doc) => PartnerModel.fromFirestore(doc))
          .toList();

      partners.sort((a, b) => a.name.compareTo(b.name));

      return partners;
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération des partenaires', e);
      return [];
    }
  }

  Stream<List<PartnerModel>> watchPartners({bool activeOnly = true}) {
    Query query = _firestore.collection('partners');

    if (activeOnly) {
      query = query.where('isActive', isEqualTo: true);
    }

    return query.snapshots().map((snapshot) {
      final partners = snapshot.docs
          .map((doc) => PartnerModel.fromFirestore(doc))
          .toList();

      partners.sort((a, b) => a.name.compareTo(b.name));

      return partners;
    });
  }

  Future<List<PartnerModel>> getPartnersByCategory(
    PartnerCategory category,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('partners')
          .where('category', isEqualTo: category.name)
          .where('isActive', isEqualTo: true)
          .get();

      final partners = querySnapshot.docs
          .map((doc) => PartnerModel.fromFirestore(doc))
          .toList();

      partners.sort((a, b) => b.rating.compareTo(a.rating));

      return partners;
    } catch (e) {
      AppLogger.error(
        'Erreur lors de la récupération des partenaires par catégorie',
        e,
      );
      return [];
    }
  }

  Future<PartnerModel?> getPartnerById(String partnerId) async {
    try {
      final doc = await _firestore.collection('partners').doc(partnerId).get();

      if (!doc.exists) return null;

      return PartnerModel.fromFirestore(doc);
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération du partenaire', e);
      return null;
    }
  }

  Future<List<PartnerModel>> searchPartners(String query) async {
    try {
      final querySnapshot = await _firestore
          .collection('partners')
          .where('isActive', isEqualTo: true)
          .get();

      final searchLower = query.toLowerCase();
      return querySnapshot.docs
          .map((doc) => PartnerModel.fromFirestore(doc))
          .where(
            (partner) =>
                partner.name.toLowerCase().contains(searchLower) ||
                partner.description.toLowerCase().contains(searchLower),
          )
          .toList();
    } catch (e) {
      AppLogger.error('Erreur lors de la recherche de partenaires', e);
      return [];
    }
  }

  Future<void> redeemOffer({
    required String userId,
    required String partnerId,
    required String offerId,
    String? transactionId,
    double? amountSaved,
  }) async {
    try {
      final redemption = PartnerRedemption(
        id: '',
        userId: userId,
        partnerId: partnerId,
        offerId: offerId,
        redeemedAt: DateTime.now(),
        transactionId: transactionId,
        amountSaved: amountSaved,
      );

      await _firestore
          .collection('partnerRedemptions')
          .add(redemption.toFirestore());

      final partnerDoc = await _firestore
          .collection('partners')
          .doc(partnerId)
          .get();
      if (partnerDoc.exists) {
        final partner = PartnerModel.fromFirestore(partnerDoc);
        final updatedOffers = partner.offers.map((offer) {
          if (offer.id == offerId) {
            return PartnerOffer(
              id: offer.id,
              title: offer.title,
              description: offer.description,
              type: offer.type,
              value: offer.value,
              promoCode: offer.promoCode,
              startDate: offer.startDate,
              endDate: offer.endDate,
              maxRedemptions: offer.maxRedemptions,
              currentRedemptions: offer.currentRedemptions + 1,
              isActive: offer.isActive,
            );
          }
          return offer;
        }).toList();

        await _firestore.collection('partners').doc(partnerId).update({
          'offers': updatedOffers.map((e) => e.toMap()).toList(),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      }

      AppLogger.info('Offre utilisée: $offerId par $userId');
    } catch (e) {
      AppLogger.error('Erreur lors de l\'utilisation de l\'offre', e);
      rethrow;
    }
  }

  Future<List<PartnerRedemption>> getUserRedemptions(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('partnerRedemptions')
          .where('userId', isEqualTo: userId)
          .orderBy('redeemedAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => PartnerRedemption.fromFirestore(doc))
          .toList();
    } catch (e) {
      AppLogger.error('Erreur lors de la récupération des utilisations', e);
      return [];
    }
  }

  Future<double> getTotalSavings(String userId) async {
    try {
      final redemptions = await getUserRedemptions(userId);
      return redemptions.fold<double>(
        0.0,
        (total, r) => total + (r.amountSaved ?? 0),
      );
    } catch (e) {
      AppLogger.error('Erreur lors du calcul des économies', e);
      return 0.0;
    }
  }

  Future<void> seedDemoPartners() async {
    try {
      final existingPartners = await getAllPartners(activeOnly: false);
      if (existingPartners.isNotEmpty) {
        AppLogger.info('Des partenaires existent déjà, pas de seed nécessaire');
        return;
      }

      final now = DateTime.now();
      final demoPartners = [
        PartnerModel(
          id: '',
          name: 'Restaurant Le Palmier',
          description:
              'Restaurant gastronomique avec cuisine locale et internationale',
          logoUrl: 'https://via.placeholder.com/150',
          category: PartnerCategory.restaurant,
          location: 'Abidjan, Plateau',
          phone: '+225 27 20 30 40 50',
          email: 'contact@lepalmier.ci',
          website: 'https://lepalmier.ci',
          offers: [
            PartnerOffer(
              id: 'offer1',
              title: '20% de réduction',
              description: 'Sur tous les plats du menu',
              type: OfferType.percentage,
              value: 20,
              promoCode: 'PALMIER20',
              startDate: now,
              endDate: now.add(const Duration(days: 90)),
              maxRedemptions: 100,
              currentRedemptions: 0,
              isActive: true,
            ),
          ],
          rating: 4.5,
          reviewCount: 128,
          isActive: true,
          isPremiumOnly: false,
          createdAt: now,
          updatedAt: now,
        ),
        PartnerModel(
          id: '',
          name: 'Boutique Fashion Style',
          description: 'Vêtements et accessoires de mode',
          logoUrl: 'https://via.placeholder.com/150',
          category: PartnerCategory.shopping,
          location: 'Abidjan, Marcory',
          phone: '+225 27 20 30 40 51',
          email: 'info@fashionstyle.ci',
          offers: [
            PartnerOffer(
              id: 'offer2',
              title: '5000 FCFA de réduction',
              description: 'Sur tout achat de 50000 FCFA et plus',
              type: OfferType.fixedAmount,
              value: 5000,
              promoCode: 'FASHION5K',
              startDate: now,
              endDate: now.add(const Duration(days: 60)),
              currentRedemptions: 0,
              isActive: true,
            ),
          ],
          rating: 4.2,
          reviewCount: 85,
          isActive: true,
          isPremiumOnly: true,
          createdAt: now,
          updatedAt: now,
        ),
        PartnerModel(
          id: '',
          name: 'Hôtel Ivoire',
          description: 'Hôtel 5 étoiles avec spa et piscine',
          logoUrl: 'https://via.placeholder.com/150',
          category: PartnerCategory.travel,
          location: 'Abidjan, Cocody',
          phone: '+225 27 20 30 40 52',
          email: 'reservation@hoteliv.ci',
          website: 'https://hoteliv.ci',
          offers: [
            PartnerOffer(
              id: 'offer3',
              title: '15% cashback',
              description: 'Sur toute réservation de chambre',
              type: OfferType.cashback,
              value: 15,
              startDate: now,
              endDate: now.add(const Duration(days: 120)),
              currentRedemptions: 0,
              isActive: true,
            ),
          ],
          rating: 4.8,
          reviewCount: 256,
          isActive: true,
          isPremiumOnly: true,
          createdAt: now,
          updatedAt: now,
        ),
        PartnerModel(
          id: '',
          name: 'Cinéma Canal Olympia',
          description: 'Complexe cinématographique moderne',
          logoUrl: 'https://via.placeholder.com/150',
          category: PartnerCategory.entertainment,
          location: 'Abidjan, Yopougon',
          phone: '+225 27 20 30 40 53',
          email: 'info@canalolympia.ci',
          offers: [
            PartnerOffer(
              id: 'offer4',
              title: '1 place gratuite',
              description: 'Pour 2 places achetées',
              type: OfferType.freebie,
              value: 0,
              promoCode: 'CINEMA3X2',
              startDate: now,
              endDate: now.add(const Duration(days: 30)),
              maxRedemptions: 50,
              currentRedemptions: 0,
              isActive: true,
            ),
          ],
          rating: 4.3,
          reviewCount: 142,
          isActive: true,
          isPremiumOnly: false,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      for (var partner in demoPartners) {
        await _firestore.collection('partners').add(partner.toFirestore());
      }

      AppLogger.info('${demoPartners.length} partenaires de démo créés');
    } catch (e) {
      AppLogger.error('Erreur lors de la création des partenaires de démo', e);
    }
  }
}
