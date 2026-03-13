'use strict';

const { Client } = require('@elastic/elasticsearch');
const config = require('./index');
const logger = require('../utils/logger');

class ElasticsearchClient {
    constructor() {
        this.client = null;
    }

    async connect() {
        const esConfig = {
            node: config.elasticsearch.node,
            maxRetries: 5,
            requestTimeout: 30000,
            sniffOnStart: false,
        };

        if (config.elasticsearch.auth.username) {
            esConfig.auth = config.elasticsearch.auth;
        }

        this.client = new Client(esConfig);

        try {
            const health = await this.client.cluster.health();
            logger.info(`Elasticsearch connected. Cluster: ${health.cluster_name}, Status: ${health.status}`);
            await this._ensureIndices();
        } catch (error) {
            logger.error('Elasticsearch connection failed:', error.message);
            throw error;
        }
    }

    async _ensureIndices() {
        const indices = {
            messages: {
                mappings: {
                    properties: {
                        conversation_id: { type: 'keyword' },
                        sender_id: { type: 'keyword' },
                        content: { type: 'text', analyzer: 'standard' },
                        message_type: { type: 'keyword' },
                        timestamp: { type: 'date' },
                        status: { type: 'keyword' },
                    },
                },
                settings: {
                    number_of_shards: 5,
                    number_of_replicas: 1,
                    'index.refresh_interval': '5s',
                },
            },
            users: {
                mappings: {
                    properties: {
                        username: { type: 'text', fields: { keyword: { type: 'keyword' } } },
                        display_name: { type: 'text', fields: { keyword: { type: 'keyword' } } },
                        email: { type: 'keyword' },
                        bio: { type: 'text' },
                        created_at: { type: 'date' },
                    },
                },
                settings: {
                    number_of_shards: 3,
                    number_of_replicas: 1,
                },
            },
            groups: {
                mappings: {
                    properties: {
                        group_name: { type: 'text', fields: { keyword: { type: 'keyword' } } },
                        description: { type: 'text' },
                        created_by: { type: 'keyword' },
                        created_at: { type: 'date' },
                        member_count: { type: 'integer' },
                    },
                },
                settings: {
                    number_of_shards: 3,
                    number_of_replicas: 1,
                },
            },
        };

        for (const [name, body] of Object.entries(indices)) {
            const indexName = `dakpion_${name}`;
            const exists = await this.client.indices.exists({ index: indexName });
            if (!exists) {
                await this.client.indices.create({ index: indexName, body });
                logger.info(`Created Elasticsearch index: ${indexName}`);
            }
        }
    }

    getClient() {
        return this.client;
    }

    async isHealthy() {
        try {
            const health = await this.client.cluster.health();
            return health.status !== 'red';
        } catch {
            return false;
        }
    }
}

module.exports = new ElasticsearchClient();
