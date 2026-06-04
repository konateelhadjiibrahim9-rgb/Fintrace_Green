const nodemailer = require('nodemailer');
const logger = require('../utils/logger');
const { AppError } = require('../middleware/errorHandler');

/**
 * Service d'envoi d'emails pour FinTrace Green
 * Supporte SMTP, SendGrid, Mailgun via configuration
 */
class EmailService {
  constructor() {
    this.transporter = null;
    this.fromEmail = process.env.EMAIL_FROM || 'noreply@fintrace.green';
    this.fromName = process.env.EMAIL_FROM_NAME || 'FinTrace Green';
    this.initializeTransporter();
  }

  /**
   * Initialise le transporteur d'emails selon la configuration
   */
  initializeTransporter() {
    try {
      const emailProvider = process.env.EMAIL_PROVIDER || 'smtp';

      switch (emailProvider) {
        case 'sendgrid':
          // Configuration SendGrid
          this.transporter = nodemailer.createTransport({
            service: 'SendGrid',
            auth: {
              user: 'apikey',
              pass: process.env.SENDGRID_API_KEY,
            },
          });
          break;

        case 'mailgun':
          // Configuration Mailgun
          this.transporter = nodemailer.createTransport({
            service: 'Mailgun',
            auth: {
              user: process.env.MAILGUN_USER,
              pass: process.env.MAILGUN_API_KEY,
            },
          });
          break;

        case 'gmail':
          // Configuration Gmail (pour développement)
          this.transporter = nodemailer.createTransport({
            service: 'Gmail',
            auth: {
              user: process.env.GMAIL_USER,
              pass: process.env.GMAIL_APP_PASSWORD,
            },
          });
          break;

        case 'smtp':
        default:
          // Configuration SMTP standard
          this.transporter = nodemailer.createTransport({
            host: process.env.SMTP_HOST || 'smtp.gmail.com',
            port: parseInt(process.env.SMTP_PORT) || 587,
            secure: process.env.SMTP_SECURE === 'true',
            auth: {
              user: process.env.SMTP_USER,
              pass: process.env.SMTP_PASS,
            },
            tls: {
              rejectUnauthorized: false,
            },
          });
          break;
      }

      logger.info(`Service email initialisé: ${emailProvider}`);
    } catch (error) {
      logger.error('Erreur initialisation service email:', error);
      // En mode développement, on peut continuer sans email
      if (process.env.NODE_ENV === 'development') {
        logger.warn('Mode développement: emails seront loggués mais non envoyés');
      }
    }
  }

  /**
   * Envoie un email générique
   * @param {Object} options - Options de l'email
   * @returns {Promise<Object>} Résultat de l'envoi
   */
  async sendEmail({ to, subject, html, text }) {
    try {
      // Vérifier la configuration
      if (!this.transporter) {
        if (process.env.NODE_ENV === 'development') {
          logger.info(`[DEV] Email simulé à ${to}: ${subject}`);
          logger.info(`[DEV] Contenu: ${text || html}`);
          return { messageId: 'dev-mode', preview: true };
        }
        throw new AppError('Service email non configuré', 500, 'EMAIL_NOT_CONFIGURED');
      }

      const mailOptions = {
        from: `"${this.fromName}" <${this.fromEmail}>`,
        to,
        subject,
        text,
        html,
      };

      const result = await this.transporter.sendMail(mailOptions);
      logger.info(`Email envoyé à ${to}: ${subject}`);

      return {
        messageId: result.messageId,
        accepted: result.accepted,
        rejected: result.rejected,
      };
    } catch (error) {
      logger.error('Erreur envoi email:', error);
      throw new AppError('Erreur lors de l\'envoi de l\'email', 500, 'EMAIL_SEND_ERROR');
    }
  }

  /**
   * Envoie un email avec le code OTP de vérification
   * @param {string} email - Adresse email du destinataire
   * @param {string} otp - Code OTP
   * @param {string} fullName - Nom complet de l'utilisateur
   * @returns {Promise<Object>} Résultat de l'envoi
   */
  async sendOTPEmail(email, otp, fullName = '') {
    const greeting = fullName ? `Bonjour ${fullName},` : 'Bonjour,';
    const subject = 'Votre code de vérification FinTrace Green';

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Vérification FinTrace Green</title>
        <style>
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background-color: #f5f5f5;
            margin: 0;
            padding: 0;
          }
          .container {
            max-width: 600px;
            margin: 0 auto;
            background-color: #ffffff;
            border-radius: 8px;
            overflow: hidden;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
          }
          .header {
            background: linear-gradient(135deg, #2E7D32 0%, #4CAF50 100%);
            padding: 30px 20px;
            text-align: center;
          }
          .header h1 {
            color: #ffffff;
            margin: 0;
            font-size: 24px;
          }
          .content {
            padding: 40px 30px;
          }
          .otp-code {
            background-color: #E8F5E9;
            border: 2px dashed #4CAF50;
            border-radius: 8px;
            padding: 20px;
            text-align: center;
            margin: 30px 0;
          }
          .otp-code .code {
            font-size: 36px;
            font-weight: bold;
            color: #1B5E20;
            letter-spacing: 8px;
            font-family: 'Courier New', monospace;
          }
          .otp-code .label {
            font-size: 14px;
            color: #666;
            margin-top: 10px;
          }
          .info {
            background-color: #FFF3E0;
            border-left: 4px solid #FF9800;
            padding: 15px;
            margin: 20px 0;
            font-size: 14px;
            color: #333;
          }
          .footer {
            background-color: #f9f9f9;
            padding: 20px;
            text-align: center;
            font-size: 12px;
            color: #666;
          }
          .logo {
            width: 60px;
            height: 60px;
            margin-bottom: 10px;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <h1>🔒 Vérification de sécurité</h1>
          </div>
          <div class="content">
            <p style="font-size: 16px; color: #333;">${greeting}</p>
            <p style="font-size: 16px; color: #333; line-height: 1.6;">
              Pour sécuriser votre compte FinTrace Green, veuillez utiliser le code de vérification suivant :
            </p>
            
            <div class="otp-code">
              <div class="code">${otp}</div>
              <div class="label">Code à 6 chiffres</div>
            </div>
            
            <div class="info">
              <strong>⚠️ Important :</strong><br>
              • Ce code est valable pendant <strong>10 minutes</strong><br>
              • Ne partagez ce code avec personne<br>
              • Si vous n'avez pas demandé ce code, ignorez cet email
            </div>
            
            <p style="font-size: 14px; color: #666; line-height: 1.6;">
              Si vous avez des questions, n'hésitez pas à contacter notre support à 
              <a href="mailto:support@fintrace.green" style="color: #4CAF50;">support@fintrace.green</a>
            </p>
          </div>
          <div class="footer">
            <p>© 2024 FinTrace Green. Tous droits réservés.</p>
            <p>Cet email a été envoyé automatiquement, merci de ne pas y répondre.</p>
          </div>
        </div>
      </body>
      </html>
    `;

    const textContent = `
${greeting}

Pour sécuriser votre compte FinTrace Green, veuillez utiliser le code de vérification suivant :

CODE DE VÉRIFICATION : ${otp}

⚠️ Important :
• Ce code est valable pendant 10 minutes
• Ne partagez ce code avec personne
• Si vous n'avez pas demandé ce code, ignorez cet email

Si vous avez des questions, contactez notre support à support@fintrace.green

© 2024 FinTrace Green. Tous droits réservés.
    `;

    return this.sendEmail({
      to: email,
      subject,
      html: htmlContent,
      text: textContent,
    });
  }

  /**
   * Envoie un email de confirmation après vérification réussie
   * @param {string} email - Adresse email du destinataire
   * @param {string} fullName - Nom complet de l'utilisateur
   * @returns {Promise<Object>} Résultat de l'envoi
   */
  async sendVerificationSuccessEmail(email, fullName = '') {
    const greeting = fullName ? `Bonjour ${fullName},` : 'Bonjour,';
    const subject = '✅ Votre compte FinTrace Green est vérifié';

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Compte vérifié - FinTrace Green</title>
        <style>
          body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background-color: #f5f5f5;
            margin: 0;
            padding: 0;
          }
          .container {
            max-width: 600px;
            margin: 0 auto;
            background-color: #ffffff;
            border-radius: 8px;
            overflow: hidden;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
          }
          .header {
            background: linear-gradient(135deg, #2E7D32 0%, #4CAF50 100%);
            padding: 30px 20px;
            text-align: center;
          }
          .header h1 {
            color: #ffffff;
            margin: 0;
            font-size: 24px;
          }
          .success-icon {
            font-size: 60px;
            text-align: center;
            margin: 30px 0;
          }
          .content {
            padding: 40px 30px;
            text-align: center;
          }
          .content h2 {
            color: #2E7D32;
            margin-bottom: 20px;
          }
          .content p {
            font-size: 16px;
            color: #333;
            line-height: 1.6;
            margin-bottom: 20px;
          }
          .cta-button {
            display: inline-block;
            background: linear-gradient(135deg, #2E7D32 0%, #4CAF50 100%);
            color: #ffffff;
            padding: 15px 40px;
            text-decoration: none;
            border-radius: 30px;
            font-weight: bold;
            margin: 20px 0;
          }
          .features {
            background-color: #E8F5E9;
            border-radius: 8px;
            padding: 20px;
            margin: 30px 0;
            text-align: left;
          }
          .features h3 {
            color: #1B5E20;
            margin-top: 0;
          }
          .features ul {
            list-style: none;
            padding: 0;
          }
          .features li {
            padding: 10px 0;
            border-bottom: 1px solid #C8E6C9;
          }
          .features li:last-child {
            border-bottom: none;
          }
          .features li::before {
            content: "✓ ";
            color: #4CAF50;
            font-weight: bold;
          }
          .footer {
            background-color: #f9f9f9;
            padding: 20px;
            text-align: center;
            font-size: 12px;
            color: #666;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <div class="header">
            <h1>🎉 Félicitations !</h1>
          </div>
          <div class="content">
            <div class="success-icon">✅</div>
            <h2>Compte vérifié avec succès</h2>
            <p>${greeting}</p>
            <p>
              Votre compte FinTrace Green a été vérifié avec succès. Vous pouvez maintenant accéder à toutes les fonctionnalités de l'application.
            </p>
            
            <div class="features">
              <h3>🚀 Fonctionnalités disponibles :</h3>
              <ul>
                <li>Suivi de vos comptes bancaires et Mobile Money</li>
                <li>Transactions sécurisées en temps réel</li>
                <li>Rapports financiers détaillés</li>
                <li>Alertes et notifications personnalisées</li>
                <li>Support client prioritaire</li>
              </ul>
            </div>
            
            <a href="${process.env.APP_URL || 'https://fintrace.green'}" class="cta-button">
              Accéder à mon compte
            </a>
          </div>
          <div class="footer">
            <p>© 2024 FinTrace Green. Tous droits réservés.</p>
            <p>Merci de votre confiance !</p>
          </div>
        </div>
      </body>
      </html>
    `;

    const textContent = `
${greeting}

✅ COMPTE VÉRIFIÉ AVEC SUCCÈS !

Votre compte FinTrace Green a été vérifié avec succès. Vous pouvez maintenant accéder à toutes les fonctionnalités de l'application.

🚀 FONCTIONNALITÉS DISPONIBLES :
✓ Suivi de vos comptes bancaires et Mobile Money
✓ Transactions sécurisées en temps réel
✓ Rapports financiers détaillés
✓ Alertes et notifications personnalisées
✓ Support client prioritaire

Accédez à votre compte : ${process.env.APP_URL || 'https://fintrace.green'}

© 2024 FinTrace Green. Tous droits réservés.
Merci de votre confiance !
    `;

    return this.sendEmail({
      to: email,
      subject,
      html: htmlContent,
      text: textContent,
    });
  }

  /**
   * Vérifie la connexion au service email
   * @returns {Promise<boolean>} true si connecté
   */
  async verifyConnection() {
    try {
      if (!this.transporter) {
        return false;
      }
      await this.transporter.verify();
      return true;
    } catch (error) {
      logger.error('Erreur vérification connexion email:', error);
      return false;
    }
  }
}

module.exports = new EmailService();
