## Setting up Redis in Laravel

1. Install and set up Redis server
2. Changes in .env:

SESSION_DRIVER=redis
SESSION_CONNECTION=default
SESSION_LIFETIME=120
SESSION_ENCRYPT=true

CACHE_STORE=redis

REDIS_CLIENT=phpredis
REDIS_HOST=127.0.0.1
REDIS_PASSWORD=null
REDIS_PORT=6379

REDIS_DB=0
REDIS_CACHE_DB=1

3. Override current 'providers' with the following in 'config/auth.php':

'providers' => [

    'users' => [
        'driver' => 'cached-eloquent',
        'model' => env('AUTH_MODEL', User::class),
    ],

],

4. Create 'CachedUserProvider.php' in 'app/Auth/CachedUserProvider':

<?php

namespace App\Auth;

use Illuminate\Auth\EloquentUserProvider;
use Illuminate\Contracts\Encryption\DecryptException;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Crypt;
use Illuminate\Support\Facades\Log;
use JsonException;

class CachedUserProvider extends EloquentUserProvider
{
  private const CACHE_TTL = 300;

  public static function cacheKey(String $identifier): string
  {
    return 'auth:user:v2:' . $identifier;
  }

  public function retrieveById($identifier)
  {
    $model = $this->createModel();
    $cache = Cache::store('redis');
    $key = self::cacheKey($identifier);

    $payload = $cache->get($key);

    // Retrieve the authenticated user from Redis.
    if (is_string($payload)) {
      try {
        $data = json_decode(
          Crypt::decryptString($payload),
          true,
          512,
          JSON_THROW_ON_ERROR
        );

        if (
          is_array($data) &&
          isset($data['attributes'], $data['roles']) &&
          is_array($data['attributes']) &&
          is_array($data['roles'])
        ) {
          $user = $model->newFromBuilder(
            $data['attributes']
          );

          $roleModel = $user->roles()->getRelated();

          $roles = $roleModel->newCollection(
            array_map(
              fn(array $attributes) =>
              $roleModel->newFromBuilder($attributes),
              $data['roles']
            )
          );

          $user->setRelation('roles', $roles);

          return $user;
        }
      } catch (DecryptException | JsonException $e) {
        Log::warning('Invalid authentication cache payload', [
          'user_id' => $identifier,
        ]);
      }
    }

    // Remove incompatible or outdated cache entries.
    if ($payload !== null) {
      $cache->forget($key);
    }

    // Cache miss: retrieve the user from PostgreSQL.
    $user = $this->newModelQuery($model)
      ->useWritePdo()
      ->where(
        $model->getAuthIdentifierName(),
        $identifier
      )
      ->first([
        'id',
        'name',
        'email',
        'password',
        'remember_token',
        'email_verified_at',
      ]);

    if (!$user) {
      return null;
    }

    // Retrieve roles from the primary database.
    $roles = $user->roles()
      ->useWritePdo()
      ->get();

    $user->setRelation('roles', $roles);

    // Store attributes, not serialized Eloquent objects.
    $data = [
      'attributes' => $user->getAttributes(),
      'roles' => $roles->map(
        fn($role) => $role->getAttributes()
      )->all(),
    ];

    $cache->put(
      $key,
      Crypt::encryptString(
        json_encode($data, JSON_THROW_ON_ERROR)
      ),
      self::CACHE_TTL
    );

    return $user;
  }
}

5. Register provider in 'app/Providers/AppServiceProvider.php' inside 'boot' method:

Auth::provider('cached-eloquent', function ($app, array $config) {
    return new CachedUserProvider(
        $app['hash'],
        $config['model']
    );
});

6. Create an observer (UserObserver.php) to run the process:

php artisan make:observer UserObserver --model=User

7. Add the following code in UserObserver.php:

<?php

namespace App\Observers;

use App\Auth\CachedUserProvider;
use App\Models\User;
use Illuminate\Contracts\Events\ShouldHandleEventsAfterCommit;
use Illuminate\Support\Facades\Cache;

class UserObserver implements ShouldHandleEventsAfterCommit
{
    public function saved(User $user): void
    {
        $this->invalidateCache($user);
    }

    public function deleted(User $user): void
    {
        $this->invalidateCache($user);
    }

    private function invalidateCache(User $user): void
    {
        Cache::store('redis')->forget(
            CachedUserProvider::cacheKey(
                $user->getAuthIdentifier()
            )
        );
    }
}

8. Laravel log method (using Sanctum):

public function login(Request $request, CaptchaService $captcha)
{

    $validator = Validator::make($request->all(), [
        'username' => 'required',
        'password' => 'required',
        'captcha' => 'required',
        'captchaKey' => 'required',
    ], [
        'username.required' => 'Username is required',
        'password.required' => 'Password is required',
        'captcha.required' => 'Captcha is required',
        'captchaKey.required' => 'Captcha key is required',
    ]);

    if ($validator->fails()) {
        return response()->json(
            [
                'errors' => $validator->errors()
            ],
            Response::HTTP_UNPROCESSABLE_ENTITY
        );
    }

    $valid = $captcha->validate(
        $request->captchaKey,
        $request->captcha
    );

    if (!$valid) {
        return response()->json(
            [
                'errors' => ['Captcha is incorrect']
            ],
            Response::HTTP_UNAUTHORIZED
        );
    }

    $credentials = [
        'email' => base64_decode($request->input('username')),
        'password' => base64_decode($request->input('password')),
    ];

    if (!Auth::guard('web')->attempt($credentials)) {
        return response()->json(['errors' => 'Incorrect email or password'], Response::HTTP_UNAUTHORIZED);
    }

    $request->session()->regenerate();

    $user = Auth::guard('web')->user();

    Cache::store('redis')->put(
        CachedUserProvider::cacheKey($user->getAuthIdentifier()),
        $user,
        now()->addMinutes(5)
    );

    return response()->json(['data' => 'success'], Response::HTTP_OK);

}

9. Laravel currentUser method:

public function currentUser()
{

    $user = request()->user();

    return response()->json([
        'data' => [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'role' => $user->getRoleNames()->first(),
        ],
    ], Response::HTTP_OK);

}

10. Run Redis server by double-clicking on `start-redis.bat`

## Check if Redis is installed (error: Class "Redis" not found)

1. PHP does not include Redis by default
2. Open CMD and run: php --ri redis
3. If you see the message 'Extension 'redis' not present', you need to install redis plugin in PHP
4. Download PHP Redis: https://downloads.php.net/~windows/pecl/releases/redis/6.3.0/
5. Search and download 'php_redis-6.3.0-8.5-nts-vs17-x64.zip'
6. Extract and find the DLL: php_redis.dll
7. Copy this file into your PHP extension directory
8. To enable PhpRedis, open 'php --ini' and add: extension=redis
9. To verify PhpRedis installation, run: php --ri redis
10. Success output: Redis Support => enabled (along with other lines)

## How to verify if app is using Redis for checking session and user information

1. Open Laravel terminal and run tinker (in-built): php artisan tinker
2. To test the session connection, run: Illuminate\Support\Facades\Redis::connection('default')->ping();
3. To test the cache connection, run: Illuminate\Support\Facades\Redis::connection('cache')->ping();
4. Run the following commands to test cache:
    a. php artisan tinker
    b. Crypt::decryptString(Crypt::encryptString('test'));
    c. Expected: "test"
    d. Test storing encrypted data in Redis:
      Cache::store('redis')->put(
        'debug:encryption',
        Crypt::encryptString('test'),
        60
      );
    e. Retrieve and decrypt it:
      Crypt::decryptString(
        Cache::store('redis')->get('debug:encryption')
      );
    f. Expected: "test"
    g. Clean up test entry: Cache::store('redis')->forget('debug:encryption');
