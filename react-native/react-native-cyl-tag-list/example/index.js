import { AppRegistry } from 'react-native';
import Root from './src/Root';
import { name as appName } from './app.json';

AppRegistry.registerComponent(appName, () => Root);

if (typeof document !== 'undefined') {
  AppRegistry.runApplication(appName, {
    rootTag: document.getElementById('root'),
  });
}
