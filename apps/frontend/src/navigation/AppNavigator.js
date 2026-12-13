import { createNativeStackNavigator } from '@react-navigation/native-stack';
import ClaimsScreen from '../screens/ClaimsScreen';
import HomeScreen from '../screens/HomeScreen';
import RegisterScreen from '../screens/RegisterScreen';

const Stack = createNativeStackNavigator();

export default function AppNavigator() {
  return (
    <Stack.Navigator initialRouteName="Accueil">
      <Stack.Screen
        component={HomeScreen}
        name="Accueil"
        options={{ title: 'AssurAuto' }}
      />
      <Stack.Screen
        component={ClaimsScreen}
        name="Mes sinistres"
        options={{ title: 'Mes sinistres' }}
      />
      <Stack.Screen
        component={RegisterScreen}
        name="Inscription"
        options={{ title: 'Inscription' }}
      />
    </Stack.Navigator>
  );
}
