import { useState } from 'react';
import { Button, StyleSheet, Text, View } from 'react-native';
import { checkDatabaseHealth } from '../services/api';

export default function HomeScreen({ navigation }) {
  const [connection, setConnection] = useState({ status: 'idle', message: '' });

  async function testConnection() {
    setConnection({ status: 'loading', message: 'Vérification en cours…' });
    try {
      const result = await checkDatabaseHealth();
      setConnection({
        status: 'success',
        message: `Connexion réussie à la base ${result.database}.`,
      });
    } catch (error) {
      setConnection({ status: 'error', message: error.message });
    }
  }

  return (
    <View style={styles.container}>
      <Text style={styles.title}>Bienvenue dans AssurAuto</Text>
      <Text style={styles.description}>
        Vérifiez d’abord que l’application peut joindre le backend et SQL Server.
      </Text>
      <Button
        onPress={() => navigation.navigate('Inscription')}
        title="Créer un compte"
      />
      <View style={styles.connectionCheck}>
        <Button
          disabled={connection.status === 'loading'}
          onPress={testConnection}
          title="Tester la connexion à la base"
        />
        {connection.message ? (
          <Text
            accessibilityLiveRegion="polite"
            style={[
              styles.connectionMessage,
              connection.status === 'success' && styles.successMessage,
              connection.status === 'error' && styles.errorMessage,
            ]}
          >
            {connection.message}
          </Text>
        ) : null}
      </View>
      <Button
        onPress={() => navigation.navigate('Mes sinistres')}
        title="Ouvrir mes sinistres"
      />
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
  connectionCheck: {
    gap: 8,
  },
  connectionMessage: {
    color: '#555',
    fontSize: 14,
    lineHeight: 20,
  },
  successMessage: {
    color: '#176B3A',
  },
  errorMessage: {
    color: '#A12A2A',
  },
});
