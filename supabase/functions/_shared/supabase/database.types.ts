export type Json = string | number | boolean | null | {
  [key: string]: Json | undefined;
} | Json[];

export type Database = {
  "graphql_public": {
    Tables: {
      [_ in never]: never;
    };
    Views: {
      [_ in never]: never;
    };
    Functions: {
      "graphql": {
        Args: {
          "extensions"?: Json;
          "operationName"?: string;
          "query"?: string;
          "variables"?: Json;
        };
        Returns: Json;
      };
    };
    Enums: {
      [_ in never]: never;
    };
    CompositeTypes: {
      [_ in never]: never;
    };
  };
  "public": {
    Tables: {
      "match_history": {
        Row: {
          "finished_at": string;
          "id": string;
          "match_id": string | null;
          "participant_user_ids": (string)[];
          "summary": NonNullable<Json>;
          "table_id": string;
          "with_bots": boolean;
        };
        ComputedFields: never;
        Insert: {
          "finished_at"?: string;
          "id"?: string;
          "match_id"?: string | null;
          "participant_user_ids": (string)[];
          "summary": NonNullable<Json>;
          "table_id": string;
        };
        Update: {
          "finished_at"?: string;
          "id"?: string;
          "match_id"?: string | null;
          "participant_user_ids"?: (string)[];
          "summary"?: NonNullable<Json>;
          "table_id"?: string;
        };
        Relationships: [
          {
            foreignKeyName: "match_history_match_id_fkey";
            columns: ["match_id"];
            isOneToOne: false;
            referencedRelation: "matches";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "match_history_table_id_fkey";
            columns: ["table_id"];
            isOneToOne: false;
            referencedRelation: "tables";
            referencedColumns: ["id"];
          },
        ];
      };
      "match_moves": {
        Row: {
          "actor_seat_index": number;
          "actor_is_bot": boolean;
          "actor_user_id": string | null;
          "command_payload": NonNullable<Json>;
          "command_type": string;
          "created_at": string;
          "id": string;
          "match_id": string;
          "result_events": NonNullable<Json>;
          "state_version": number;
        };
        ComputedFields: never;
        Insert: {
          "actor_seat_index": number;
          "actor_is_bot"?: boolean;
          "actor_user_id"?: string | null;
          "command_payload": NonNullable<Json>;
          "command_type": string;
          "created_at"?: string;
          "id": string;
          "match_id": string;
          "result_events"?: NonNullable<Json>;
          "state_version": number;
        };
        Update: {
          "actor_seat_index"?: number;
          "actor_is_bot"?: boolean;
          "actor_user_id"?: string | null;
          "command_payload"?: NonNullable<Json>;
          "command_type"?: string;
          "created_at"?: string;
          "id"?: string;
          "match_id"?: string;
          "result_events"?: NonNullable<Json>;
          "state_version"?: number;
        };
        Relationships: [
          {
            foreignKeyName: "match_moves_actor_user_id_fkey";
            columns: ["actor_user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["user_id"];
          },
          {
            foreignKeyName: "match_moves_match_id_fkey";
            columns: ["match_id"];
            isOneToOne: false;
            referencedRelation: "matches";
            referencedColumns: ["id"];
          },
        ];
      };
      "match_private_states": {
        Row: {
          "match_id": string;
          "private_state": NonNullable<Json>;
          "updated_at": string;
        };
        ComputedFields: never;
        Insert: {
          "match_id": string;
          "private_state": NonNullable<Json>;
          "updated_at"?: string;
        };
        Update: {
          "match_id"?: string;
          "private_state"?: NonNullable<Json>;
          "updated_at"?: string;
        };
        Relationships: [
          {
            foreignKeyName: "match_private_states_match_id_fkey";
            columns: ["match_id"];
            isOneToOne: true;
            referencedRelation: "matches";
            referencedColumns: ["id"];
          },
        ];
      };
      "matches": {
        Row: {
          "aborted_reason": string | null;
          "disconnected_user_ids": (string)[];
          "finished_at": string | null;
          "id": string;
          "last_move_id": string | null;
          "match_number": number;
          "pause_expires_at": string | null;
          "paused_at": string | null;
          "public_state": NonNullable<Json>;
          "started_at": string;
          "state_version": number;
          "status": string;
          "table_id": string;
          "winner_seat_index": number | null;
        };
        ComputedFields: never;
        Insert: {
          "aborted_reason"?: string | null;
          "disconnected_user_ids"?: (string)[];
          "finished_at"?: string | null;
          "id"?: string;
          "last_move_id"?: string | null;
          "match_number": number;
          "pause_expires_at"?: string | null;
          "paused_at"?: string | null;
          "public_state": NonNullable<Json>;
          "started_at"?: string;
          "state_version"?: number;
          "status"?: string;
          "table_id": string;
          "winner_seat_index"?: number | null;
        };
        Update: {
          "aborted_reason"?: string | null;
          "disconnected_user_ids"?: (string)[];
          "finished_at"?: string | null;
          "id"?: string;
          "last_move_id"?: string | null;
          "match_number"?: number;
          "pause_expires_at"?: string | null;
          "paused_at"?: string | null;
          "public_state"?: NonNullable<Json>;
          "started_at"?: string;
          "state_version"?: number;
          "status"?: string;
          "table_id"?: string;
          "winner_seat_index"?: number | null;
        };
        Relationships: [
          {
            foreignKeyName: "matches_table_id_fkey";
            columns: ["table_id"];
            isOneToOne: false;
            referencedRelation: "tables";
            referencedColumns: ["id"];
          },
        ];
      };
      "profiles": {
        Row: {
          "account_type": string;
          "created_at": string;
          "display_name": string;
          "guest_code": string;
          "merged_at": string | null;
          "merged_into_user_id": string | null;
          "updated_at": string;
          "user_id": string;
        };
        ComputedFields: never;
        Insert: {
          "account_type"?: string;
          "created_at"?: string;
          "display_name": string;
          "guest_code": string;
          "merged_at"?: string | null;
          "merged_into_user_id"?: string | null;
          "updated_at"?: string;
          "user_id": string;
        };
        Update: {
          "account_type"?: string;
          "created_at"?: string;
          "display_name"?: string;
          "guest_code"?: string;
          "merged_at"?: string | null;
          "merged_into_user_id"?: string | null;
          "updated_at"?: string;
          "user_id"?: string;
        };
        Relationships: [
          {
            foreignKeyName: "profiles_merged_into_user_id_fkey";
            columns: ["merged_into_user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["user_id"];
          },
        ];
      };
      "table_invites": {
        Row: {
          "created_at": string;
          "expires_at": string;
          "id": string;
          "invitee_user_id": string;
          "inviter_user_id": string;
          "responded_at": string | null;
          "status": string;
          "table_id": string;
        };
        ComputedFields: never;
        Insert: {
          "created_at"?: string;
          "expires_at"?: string;
          "id"?: string;
          "invitee_user_id": string;
          "inviter_user_id": string;
          "responded_at"?: string | null;
          "status"?: string;
          "table_id": string;
        };
        Update: {
          "created_at"?: string;
          "expires_at"?: string;
          "id"?: string;
          "invitee_user_id"?: string;
          "inviter_user_id"?: string;
          "responded_at"?: string | null;
          "status"?: string;
          "table_id"?: string;
        };
        Relationships: [
          {
            foreignKeyName: "table_invites_invitee_user_id_fkey";
            columns: ["invitee_user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["user_id"];
          },
          {
            foreignKeyName: "table_invites_inviter_user_id_fkey";
            columns: ["inviter_user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["user_id"];
          },
          {
            foreignKeyName: "table_invites_table_id_fkey";
            columns: ["table_id"];
            isOneToOne: false;
            referencedRelation: "tables";
            referencedColumns: ["id"];
          },
        ];
      };
      "table_players": {
        Row: {
          "bot_code": string | null;
          "id": string;
          "joined_at": string;
          "is_bot": boolean;
          "left_at": string | null;
          "seat_index": number;
          "table_id": string;
          "table_losses": number;
          "user_id": string | null;
        };
        ComputedFields: never;
        Insert: {
          "bot_code"?: string | null;
          "id"?: string;
          "joined_at"?: string;
          "is_bot"?: boolean;
          "left_at"?: string | null;
          "seat_index": number;
          "table_id": string;
          "table_losses"?: number;
          "user_id"?: string | null;
        };
        Update: {
          "bot_code"?: string | null;
          "id"?: string;
          "joined_at"?: string;
          "is_bot"?: boolean;
          "left_at"?: string | null;
          "seat_index"?: number;
          "table_id"?: string;
          "table_losses"?: number;
          "user_id"?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "table_players_table_id_fkey";
            columns: ["table_id"];
            isOneToOne: false;
            referencedRelation: "tables";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "table_players_user_id_fkey";
            columns: ["user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["user_id"];
          },
        ];
      };
      "tables": {
        Row: {
          "created_at": string;
          "host_user_id": string;
          "id": string;
          "max_players": number;
          "status": string;
          "updated_at": string;
        };
        ComputedFields: never;
        Insert: {
          "created_at"?: string;
          "host_user_id": string;
          "id"?: string;
          "max_players"?: number;
          "status"?: string;
          "updated_at"?: string;
        };
        Update: {
          "created_at"?: string;
          "host_user_id"?: string;
          "id"?: string;
          "max_players"?: number;
          "status"?: string;
          "updated_at"?: string;
        };
        Relationships: [
          {
            foreignKeyName: "tables_host_user_id_fkey";
            columns: ["host_user_id"];
            isOneToOne: false;
            referencedRelation: "profiles";
            referencedColumns: ["user_id"];
          },
        ];
      };
    };
    Views: {
      [_ in never]: never;
    };
    Functions: {
      "abort_paused_match": {
        Args: {
          "p_aborted_reason": string;
          "p_close_table": boolean;
          "p_match_id": string;
          "p_now": string;
          "p_removed_user_ids": (string)[];
          "p_table_id": string;
        };
        Returns: boolean;
      };
      "commit_match_move": {
        Args: {
          "p_actor_seat_index": number;
          "p_actor_user_id": string;
          "p_command_payload": Json;
          "p_command_type": string;
          "p_expected_version": number;
          "p_history_participant_ids"?: (string)[];
          "p_history_summary"?: Json;
          "p_match_id": string;
          "p_move_id": string;
          "p_next_match_status": string;
          "p_next_private_state": Json;
          "p_next_public_state": Json;
          "p_result_events": Json;
          "p_table_id": string;
          "p_updated_table_losses"?: Json;
          "p_winner_seat_index"?: number;
        };
        Returns: {
          "committed": boolean;
          "current_status": string;
          "current_version": number;
        }[];
      };
      "merge_guest_into_account": {
        Args: { "p_account_user_id": string; "p_guest_user_id": string };
        Returns: Json;
      };
      "set_match_player_connection": {
        Args: {
          "p_connected": boolean;
          "p_match_id": string;
          "p_now": string;
          "p_pause_timeout_seconds": number;
          "p_user_id": string;
        };
        Returns: {
          "current_status": string;
          "previous_status": string;
          "was_disconnected": boolean;
        }[];
      };
    };
    Enums: {
      [_ in never]: never;
    };
    CompositeTypes: {
      [_ in never]: never;
    };
  };
};

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">;

type DefaultSchema =
  DatabaseWithoutInternals[Extract<keyof Database, "public">];

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  } ? keyof (
      & DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
        "Tables"
      ]
      & DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
        "Views"
      ]
    )
    : never = never,
> = DefaultSchemaTableNameOrOptions extends
  { schema: keyof DatabaseWithoutInternals } ? (
    & DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
      "Tables"
    ]
    & DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
      "Views"
    ]
  )[TableName] extends {
    Row: infer R;
  } ? R
  : never
  : DefaultSchemaTableNameOrOptions extends
    keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[
      DefaultSchemaTableNameOrOptions
    ] extends {
      Row: infer R;
    } ? R
    : never
  : never;

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  } ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
      "Tables"
    ]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends
  { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
    "Tables"
  ][TableName] extends {
    Insert: infer I;
  } ? I
  : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I;
    } ? I
    : never
  : never;

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  } ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
      "Tables"
    ]
    : never = never,
> = DefaultSchemaTableNameOrOptions extends
  { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]][
    "Tables"
  ][TableName] extends {
    Update: infer U;
  } ? U
  : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U;
    } ? U
    : never
  : never;

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  } ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]][
      "Enums"
    ]
    : never = never,
> = DefaultSchemaEnumNameOrOptions extends
  { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][
    EnumName
  ]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never;

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  } ? keyof DatabaseWithoutInternals[
      PublicCompositeTypeNameOrOptions["schema"]
    ]["CompositeTypes"]
    : never = never,
> = PublicCompositeTypeNameOrOptions extends
  { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]][
    "CompositeTypes"
  ][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends
    keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never;

export const Constants = {
  "graphql_public": {
    Enums: {},
  },
  "public": {
    Enums: {},
  },
} as const;
