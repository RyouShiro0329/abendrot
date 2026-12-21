package org.abendrot.signin;

import android.app.Activity;
import android.os.CancellationSignal;

import androidx.annotation.NonNull;
import androidx.credentials.ClearCredentialStateRequest;
import androidx.credentials.Credential;
import androidx.credentials.CredentialManager;
import androidx.credentials.CredentialManagerCallback;
import androidx.credentials.CustomCredential;
import androidx.credentials.GetCredentialRequest;
import androidx.credentials.GetCredentialResponse;
import androidx.credentials.exceptions.ClearCredentialException;
import androidx.credentials.exceptions.GetCredentialCancellationException;
import androidx.credentials.exceptions.GetCredentialException;
import androidx.credentials.exceptions.NoCredentialException;

import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption;
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.Executor;
import java.util.concurrent.Executors;

/**
 * 往日餘暉 Android 版的 Google 登入：用系統的 Credential Manager 跳出 Google 帳號選單，
 * 拿到 Google ID 權杖（受眾是網頁版 OAuth 用戶端），交給遊戲去換 Firebase 登入（scripts/cloud_android.gd）。
 * 信號：signed_in(id_token, name)、sign_in_failed(message)。
 */
public class GoogleSignInPlugin extends GodotPlugin {
    private final Executor executor = Executors.newSingleThreadExecutor();

    public GoogleSignInPlugin(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "GoogleSignIn";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo("signed_in", String.class, String.class));
        s.add(new SignalInfo("sign_in_failed", String.class));
        return s;
    }

    /** 跳出 Google 帳號選單。serverClientId＝網頁版 OAuth 用戶端 ID（Firebase 驗證 ID 權杖用的那一個）。 */
    @UsedByGodot
    public void signIn(String serverClientId) {
        final Activity activity = getActivity();
        if (activity == null) {
            emitSignal("sign_in_failed", "找不到畫面");
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                CredentialManager cm = CredentialManager.create(activity);
                GetSignInWithGoogleOption option = new GetSignInWithGoogleOption.Builder(serverClientId).build();
                GetCredentialRequest request = new GetCredentialRequest.Builder().addCredentialOption(option).build();
                cm.getCredentialAsync(activity, request, new CancellationSignal(), executor,
                        new CredentialManagerCallback<GetCredentialResponse, GetCredentialException>() {
                            @Override
                            public void onResult(GetCredentialResponse response) {
                                Credential c = response.getCredential();
                                if (c instanceof CustomCredential && GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL.equals(c.getType())) {
                                    try {
                                        GoogleIdTokenCredential g = GoogleIdTokenCredential.createFrom(c.getData());
                                        String name = g.getDisplayName() != null ? g.getDisplayName() : "";
                                        emitSignal("signed_in", g.getIdToken(), name);
                                    } catch (Exception e) {
                                        emitSignal("sign_in_failed", "Google 回傳的資料無法辨識：" + e.getMessage());
                                    }
                                } else {
                                    emitSignal("sign_in_failed", "Google 回傳的不是登入憑證");
                                }
                            }

                            @Override
                            public void onError(GetCredentialException e) {
                                if (e instanceof GetCredentialCancellationException) {
                                    emitSignal("sign_in_failed", "已取消登入");
                                } else if (e instanceof NoCredentialException) {
                                    emitSignal("sign_in_failed", "這台手機沒有可用的 Google 帳號");
                                } else {
                                    emitSignal("sign_in_failed", e.getClass().getSimpleName() + "：" + e.getMessage());
                                }
                            }
                        });
            } catch (Exception e) {
                emitSignal("sign_in_failed", e.getClass().getSimpleName() + "：" + e.getMessage());
            }
        });
    }

    /** 登出：清掉系統記住的選擇，下次登入會重新跳帳號選單。 */
    @UsedByGodot
    public void signOut() {
        final Activity activity = getActivity();
        if (activity == null) return;
        CredentialManager cm = CredentialManager.create(activity);
        cm.clearCredentialStateAsync(new ClearCredentialStateRequest(), new CancellationSignal(), executor,
                new CredentialManagerCallback<Void, ClearCredentialException>() {
                    @Override public void onResult(Void v) { }
                    @Override public void onError(ClearCredentialException e) { }
                });
    }
}
