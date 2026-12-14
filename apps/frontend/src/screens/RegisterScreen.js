import { useState } from 'react';
import { Button, StyleSheet, Text, TextInput, View } from 'react-native';
import { registerUser } from '../services/api';

export default function RegisterScreen({ navigation }) {
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [message, setMessage] = useState('');
  const [registered, setRegistered] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  async function submit() {
    if (!fullName.trim() || !email.trim() || password.length < 8) {
      setMessage('Saisis ton nom, un e-mail et un mot de passe de 8 caractères minimum.');
      return;
    }

    setSubmitting(true);
    setMessage('');
    try {
      const session = await registerUser({
        fullName: fullName.trim(),
        email: email.trim(),
        password,
      });
      setPassword('');
      setMessage(
        `Compte créé pour ${session.user.email}. La connexion sera ajoutée ensuite.`,
      );
      setRegistered(true);
    } catch (error) {
      setMessage(error.message);
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <View style={styles.container}>
      <Text style={styles.title}>Créer un compte</Text>
      <Text style={styles.description}>
        Ton compte sera enregistré dans la base AssurAuto.
      </Text>

      {!registered ? (
        <>
          <TextInput
            accessibilityLabel="Nom complet"
            autoCapitalize="words"
            onChangeText={setFullName}
            placeholder="Nom complet"
            style={styles.input}
            value={fullName}
          />
          <TextInput
            accessibilityLabel="Adresse e-mail"
            autoCapitalize="none"
            keyboardType="email-address"
            onChangeText={setEmail}
            placeholder="Adresse e-mail"
            style={styles.input}
            value={email}
          />
          <TextInput
            accessibilityLabel="Mot de passe"
            autoCapitalize="none"
            onChangeText={setPassword}
            placeholder="Mot de passe (8 caractères minimum)"
            secureTextEntry
            style={styles.input}
            value={password}
          />
          <Button
            disabled={submitting}
            onPress={submit}
            title={submitting ? 'Création en cours…' : 'Créer mon compte'}
          />
        </>
      ) : (
        <Button
          onPress={() => navigation.goBack()}
          title="Retour à l’accueil"
        />
      )}

      {message ? (
        <Text
          accessibilityLiveRegion="polite"
          style={[styles.message, registered && styles.success]}
        >
          {message}
        </Text>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    gap: 16,
    justifyContent: 'center',
    padding: 24,
  },
  title: {
    fontSize: 24,
    fontWeight: '700',
  },
  description: {
    color: '#555',
    fontSize: 16,
    lineHeight: 23,
  },
  input: {
    borderColor: '#999',
    borderRadius: 6,
    borderWidth: 1,
    fontSize: 16,
    minHeight: 48,
    paddingHorizontal: 12,
  },
  message: {
    color: '#A12A2A',
    fontSize: 14,
    lineHeight: 20,
  },
  success: {
    color: '#176B3A',
  },
});
