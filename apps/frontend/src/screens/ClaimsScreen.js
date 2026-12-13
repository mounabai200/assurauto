import { Button, StyleSheet, Text, View } from 'react-native';

export default function ClaimsScreen({ navigation }) {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>Mes sinistres</Text>
      <Text style={styles.description}>
        Cet écran est encore vide : nous ajouterons la liste des dossiers dans
        une prochaine étape.
      </Text>
      <Button onPress={() => navigation.goBack()} title="Retour à l’accueil" />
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
});
