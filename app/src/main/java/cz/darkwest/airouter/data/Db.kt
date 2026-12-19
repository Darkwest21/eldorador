package cz.darkwest.airouter.data

import android.content.Context
import androidx.room.Dao
import androidx.room.Database
import androidx.room.Entity
import androidx.room.Index
import androidx.room.Insert
import androidx.room.PrimaryKey
import androidx.room.Query
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.Transaction
import androidx.room.Update
import androidx.room.Upsert
import kotlinx.coroutines.flow.Flow

object MsgStatus {
    const val OK = "ok"
    const val STREAMING = "streaming"
    const val ERROR = "error"
    const val PARTIAL = "partial"
}

@Entity(tableName = "conversations")
data class ConversationEntity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val title: String,
    val createdAt: Long,
    val updatedAt: Long,
)

@Entity(tableName = "messages", indices = [Index("convId")])
data class MessageEntity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val convId: Long,
    val role: String,
    val content: String,
    val createdAt: Long,
    val provider: String? = null,
    val model: String? = null,
    val latencyMs: Long? = null,
    val fallbackFrom: String? = null,
    val status: String = MsgStatus.OK,
    val error: String? = null,
    val compareGroup: Long? = null,
    val selected: Boolean = true,
    val category: String? = null,
    val images: String? = null,
)

@Entity(tableName = "api_keys")
data class ApiKeyEntity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val provider: String,
    val label: String,
    val cipher: String,
    val iv: String,
    val enabled: Boolean = true,
    val lastStatus: String? = null,
    val lastCheck: Long = 0,
)

@Entity(tableName = "models", primaryKeys = ["provider", "modelId"])
data class ModelEntity(
    val provider: String,
    val modelId: String,
    val contextLength: Int,
    val free: Boolean,
    val supportsReasoning: Boolean,
    val hidden: Boolean = false,
    val custom: Boolean = false,
    val fetchedAt: Long = 0,
    val brokenUntil: Long = 0,
)

@Entity(tableName = "chains")
data class ChainEntity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val category: String,
    val position: Int,
    val provider: String,
    val modelId: String,
)

@Entity(tableName = "request_log", indices = [Index("provider"), Index("ts")])
data class RequestLogEntity(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val provider: String,
    val modelId: String,
    val ts: Long,
    val tokens: Int,
    val ok: Boolean,
)

@Entity(tableName = "limits")
data class LimitEntity(
    @PrimaryKey val provider: String,
    val rpm: Int,
    val rpd: Int,
)

@Dao
interface ConversationDao {
    @Query("SELECT * FROM conversations ORDER BY updatedAt DESC")
    fun all(): Flow<List<ConversationEntity>>

    @Query("SELECT * FROM conversations WHERE id = :id")
    suspend fun get(id: Long): ConversationEntity?

    @Insert
    suspend fun insert(c: ConversationEntity): Long

    @Query("UPDATE conversations SET updatedAt = :t WHERE id = :id")
    suspend fun touch(id: Long, t: Long)

    @Query("DELETE FROM conversations WHERE id = :id")
    suspend fun delete(id: Long)

    @Query("DELETE FROM conversations")
    suspend fun deleteAll()

    @Query("SELECT * FROM conversations ORDER BY id")
    suspend fun list(): List<ConversationEntity>
}

@Dao
interface MessageDao {
    @Query("SELECT * FROM messages WHERE convId = :convId ORDER BY id")
    fun flow(convId: Long): Flow<List<MessageEntity>>

    @Query("SELECT * FROM messages WHERE convId = :convId ORDER BY id")
    suspend fun list(convId: Long): List<MessageEntity>

    @Query("SELECT * FROM messages WHERE id = :id")
    suspend fun get(id: Long): MessageEntity?

    @Insert
    suspend fun insert(m: MessageEntity): Long

    @Update
    suspend fun update(m: MessageEntity)

    @Query("UPDATE messages SET content = :content WHERE id = :id")
    suspend fun setContent(id: Long, content: String)

    @Query("UPDATE messages SET status = 'partial' WHERE status = 'streaming'")
    suspend fun markInterrupted()

    @Query("UPDATE messages SET selected = 0 WHERE compareGroup = :group AND role = 'assistant'")
    suspend fun unselectGroup(group: Long)

    @Query("UPDATE messages SET selected = 1 WHERE id = :id")
    suspend fun select(id: Long)

    @Query("SELECT images FROM messages WHERE images IS NOT NULL")
    suspend fun allImages(): List<String>

    @Query("DELETE FROM messages WHERE convId = :convId")
    suspend fun deleteConv(convId: Long)

    @Query("DELETE FROM messages")
    suspend fun deleteAll()

    @Query("SELECT COUNT(*) FROM messages")
    suspend fun count(): Int

    @Query("SELECT * FROM messages ORDER BY id")
    suspend fun listAll(): List<MessageEntity>
}

@Dao
interface KeyDao {
    @Query("SELECT * FROM api_keys ORDER BY provider, id")
    fun all(): Flow<List<ApiKeyEntity>>

    @Query("SELECT * FROM api_keys ORDER BY provider, id")
    suspend fun list(): List<ApiKeyEntity>

    @Query("SELECT * FROM api_keys WHERE provider = :provider ORDER BY id")
    suspend fun byProvider(provider: String): List<ApiKeyEntity>

    @Query("SELECT * FROM api_keys WHERE id = :id")
    suspend fun get(id: Long): ApiKeyEntity?

    @Insert
    suspend fun insert(k: ApiKeyEntity): Long

    @Query("UPDATE api_keys SET lastStatus = :status, lastCheck = :t WHERE id = :id")
    suspend fun setStatus(id: Long, status: String, t: Long)

    @Query("UPDATE api_keys SET enabled = :enabled WHERE id = :id")
    suspend fun setEnabled(id: Long, enabled: Boolean)

    @Query("DELETE FROM api_keys WHERE id = :id")
    suspend fun delete(id: Long)
}

@Dao
interface ModelDao {
    @Query("SELECT * FROM models ORDER BY provider, modelId")
    fun all(): Flow<List<ModelEntity>>

    @Query("SELECT * FROM models")
    suspend fun list(): List<ModelEntity>

    @Query("SELECT * FROM models WHERE provider = :provider")
    suspend fun byProvider(provider: String): List<ModelEntity>

    @Query("SELECT * FROM models WHERE provider = :provider AND modelId = :modelId")
    suspend fun get(provider: String, modelId: String): ModelEntity?

    @Upsert
    suspend fun upsert(list: List<ModelEntity>)

    @Query("UPDATE models SET hidden = :hidden WHERE provider = :provider AND modelId = :modelId")
    suspend fun setHidden(provider: String, modelId: String, hidden: Boolean)

    @Query("UPDATE models SET brokenUntil = :until WHERE provider = :provider AND modelId = :modelId")
    suspend fun setBroken(provider: String, modelId: String, until: Long)

    @Query("DELETE FROM models WHERE provider = :provider AND custom = 0 AND fetchedAt < :before")
    suspend fun deleteStale(provider: String, before: Long)

    @Query("DELETE FROM models WHERE provider = :provider AND modelId = :modelId")
    suspend fun delete(provider: String, modelId: String)
}

@Dao
abstract class ChainDao {
    @Query("SELECT * FROM chains ORDER BY category, position")
    abstract fun all(): Flow<List<ChainEntity>>

    @Query("SELECT * FROM chains ORDER BY category, position")
    abstract suspend fun list(): List<ChainEntity>

    @Query("SELECT * FROM chains WHERE category = :category ORDER BY position")
    abstract suspend fun byCategory(category: String): List<ChainEntity>

    @Insert
    abstract suspend fun insertAll(list: List<ChainEntity>)

    @Query("DELETE FROM chains WHERE category = :category")
    abstract suspend fun clear(category: String)

    @Query("DELETE FROM chains WHERE NOT EXISTS (SELECT 1 FROM models m WHERE m.provider = chains.provider AND m.modelId = chains.modelId)")
    abstract suspend fun deleteMissing()

    @Transaction
    open suspend fun replace(category: String, list: List<ChainEntity>) {
        clear(category)
        insertAll(list.mapIndexed { i, e -> e.copy(id = 0, category = category, position = i) })
    }
}

@Dao
interface LogDao {
    @Insert
    suspend fun insert(e: RequestLogEntity)

    @Query("SELECT * FROM request_log WHERE ts >= :since")
    fun since(since: Long): Flow<List<RequestLogEntity>>

    @Query("SELECT COUNT(*) FROM request_log WHERE provider = :provider AND ts >= :since")
    suspend fun countSince(provider: String, since: Long): Int

    @Query("DELETE FROM request_log WHERE ts < :before")
    suspend fun prune(before: Long)
}

@Dao
interface LimitDao {
    @Query("SELECT * FROM limits")
    fun all(): Flow<List<LimitEntity>>

    @Query("SELECT * FROM limits")
    suspend fun list(): List<LimitEntity>

    @Query("SELECT * FROM limits WHERE provider = :provider")
    suspend fun get(provider: String): LimitEntity?

    @Upsert
    suspend fun upsert(l: LimitEntity)
}

@Database(
    entities = [
        ConversationEntity::class, MessageEntity::class, ApiKeyEntity::class, ModelEntity::class,
        ChainEntity::class, RequestLogEntity::class, LimitEntity::class,
    ],
    version = 2,
    exportSchema = false,
)
abstract class AppDb : RoomDatabase() {
    abstract fun conversationDao(): ConversationDao
    abstract fun messageDao(): MessageDao
    abstract fun keyDao(): KeyDao
    abstract fun modelDao(): ModelDao
    abstract fun chainDao(): ChainDao
    abstract fun logDao(): LogDao
    abstract fun limitDao(): LimitDao

    companion object {
        /** v2: fotky u zpráv – jen přidá sloupec, nic se nemaže. */
        private val M1_2 = object : androidx.room.migration.Migration(1, 2) {
            override fun migrate(db: androidx.sqlite.db.SupportSQLiteDatabase) {
                db.execSQL("ALTER TABLE messages ADD COLUMN images TEXT")
            }
        }

        fun create(ctx: Context): AppDb =
            Room.databaseBuilder(ctx, AppDb::class.java, "airouter.db")
                .addMigrations(M1_2)
                .fallbackToDestructiveMigration()
                .build()
    }
}
